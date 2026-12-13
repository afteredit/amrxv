import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:amir_os/data/api_client.dart';
import 'package:amir_os/data/database.dart';
import 'package:amir_os/data/models.dart';
import 'package:amir_os/data/repositories.dart';
import 'package:amir_os/data/sync_engine.dart';

void main() {
  late AppDatabase db;
  late Repositories repos;
  late List<Map<String, Object?>> requests;
  late ApiClient api;
  late SyncEngine sync;

  /// Builds a client whose handler records every request envelope.
  void server(void Function(Map<String, Object?> req, Map<String, Object?> res)
      handler) {
    api = ApiClient(
      httpClient: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, Object?>;
        requests.add(body);
        final res = <String, Object?>{
          'success': true,
          'data': null,
          'error': null,
          'serverTimestamp': '2026-12-12T10:00:00.000Z',
          'schemaVersion': 1,
        };
        handler(body, res);
        return http.Response(
          jsonEncode(res),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      endpoint: 'https://example.test/exec',
      readAccessToken: () async => 'access-token-abc',
      readDeviceId: () async => 'device-1',
    );
    // The engine holds its own reference, so rebuild it around the client
    // that actually talks to the stub server.
    sync.dispose();
    sync = SyncEngine(api: api, db: db, repos: repos);
  }

  setUp(() {
    db = AppDatabase.forTesting(sqlite3.openInMemory());
    repos = Repositories(db);
    requests = [];
    sync = SyncEngine(api: ApiClient(endpoint: ''), db: db, repos: repos);
  });

  tearDown(() {
    AppDatabase.close();
    sync.dispose();
  });

  group('request envelope', () {
    test('push sends the agreed envelope with auth', () async {
      server((req, res) {
        if (req['action'] == 'push') {
          res['data'] = {'applied': 1, 'rejected': <Object>[]};
        }
      });

      repos.saveTask(Task(
        id: 't1',
        title: 'Hello',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      ));
      expect(db.pendingCount, 1);

      final status = await sync.sync();

      expect(status.serverReachable, isTrue);
      expect(status.pendingCount, 0, reason: 'queue must be drained');

      final req = requests.firstWhere((r) => r['action'] == 'push');
      expect(req['action'], 'push');
      expect(req['accessToken'], 'access-token-abc');
      expect(req['deviceId'], 'device-1');
      expect(req['schemaVersion'], 1);
      expect(req['requestId'], isNotEmpty);
      expect(DateTime.parse(req['timestamp'] as String), isNotNull);

      final payload = req['payload'] as Map<String, Object?>;
      expect(payload['entity'], 'tasks');
      final ops = payload['operations'] as List;
      expect(ops, hasLength(1));
      expect((ops.first as Map<String, Object?>)['op'], 'upsert');
      expect((ops.first as Map<String, Object?>)['entityId'], 't1');
    });

    test('a validation rejection drops only that row, valid ones drain',
        () async {
      server((req, res) {
        if (req['action'] == 'push') {
          res['data'] = {
            'applied': 1,
            'rejected': [
              {
                'entityId': 'bad',
                'code': 'validation',
                'message': 'title الزامی است',
              }
            ],
          };
        }
      });

      repos.saveTask(Task(
        id: 'good',
        title: 'ok',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      ));
      repos.saveTask(Task(
        id: 'bad',
        title: '  ',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      ));

      await sync.sync();

      expect(db.pendingSync(), isEmpty,
          reason: 'good drained; bad is a permanent rejection and is dropped');
      expect(repos.task('good'), isNotNull);
      expect(repos.task('bad'), isNotNull,
          reason: 'the record itself stays in the database');
    });

    test('a retryable rejection keeps the row and records why', () async {
      server((req, res) {
        if (req['action'] == 'push') {
          res['data'] = {
            'applied': 1,
            'rejected': [
              {
                'entityId': 'flaky',
                'code': 'server_error',
                'message': 'try later',
              }
            ],
          };
        }
      });

      repos.saveTask(Task(
        id: 'flaky',
        title: 'x',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      ));

      await sync.sync();

      final pending = db.pendingSync();
      expect(pending, hasLength(1));
      expect(pending.first['entity_id'], 'flaky');
      expect(pending.first['attempts'], 1);
      expect(pending.first['last_error'], contains('server_error'));
    });

    test('a server error keeps everything queued for a retry', () async {
      server((req, res) {
        if (req['action'] == 'push') {
          res['success'] = false;
          res['error'] = {'code': 'server_error', 'message': 'boom'};
        }
      });

      repos.saveTask(Task(
        id: 't1',
        title: 'Hello',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      ));

      final status = await sync.sync();

      expect(status.phase, SyncPhase.error);
      expect(status.pendingCount, 1);
      expect(db.pendingSync().first['attempts'], greaterThan(0));
    });

    test('auth failure surfaces as an error, not a crash', () async {
      server((req, res) {
        res['success'] = false;
        res['error'] = {'code': 'unauthorized', 'message': 'expired'};
      });
      repos.saveTask(Task(
        id: 't1',
        title: 'x',
        createdAt: '2026-12-12T00:00:00.000Z',
        updatedAt: '2026-12-12T00:00:00.000Z',
      ));

      final status = await sync.sync();
      expect(status.phase, SyncPhase.error);
      expect(status.serverReachable, isTrue,
          reason: 'the server answered — we are simply not authorised');
      expect(status.pendingCount, 1);
    });
  });

  group('pull', () {
    test('applies new rows and stores the cursor', () async {
      server((req, res) {
        if (req['action'] == 'push') {
          res['data'] = {'applied': 0, 'rejected': <Object>[]};
        }
        if (req['action'] == 'pull') {
          res['data'] = {
            'changes': {
              'tasks': [
                {
                  'id': 'srv-1',
                  'title': 'From server',
                  'notes': '',
                  'category': 'personal',
                  'priority': 2,
                  'status': 'todo',
                  'created_at': '2026-12-11T00:00:00.000Z',
                  'updated_at': '2026-12-11T09:00:00.000Z',
                  'version': 4,
                  'deleted': 0,
                }
              ],
            },
            'serverTimestamp': '2026-12-12T10:00:00.000Z',
          };
        }
      });

      await sync.sync();

      final pulled = repos.task('srv-1');
      expect(pulled, isNotNull);
      expect(pulled!.title, 'From server');
      expect(pulled.version, 4);
      expect(db.getSyncState('last_pull_at'), '2026-12-12T10:00:00.000Z');
    });

    test('does not clobber a row that is still queued locally', () async {
      // Local edit has not been pushed yet: the server refuses it this round
      // but the pull still runs, so the queue guard must protect the row.
      repos.saveTask(Task(
        id: 't1',
        title: 'Local newer',
        createdAt: '2026-12-10T00:00:00.000Z',
        updatedAt: '2026-12-12T09:00:00.000Z',
        version: 5,
      ));
      expect(db.pendingCount, 1);

      server((req, res) {
        if (req['action'] == 'push') {
          res['data'] = {
            'applied': 0,
            'rejected': [
              {'entityId': 't1', 'code': 'server_error', 'message': 'busy'}
            ],
          };
        }
        if (req['action'] == 'pull') {
          res['data'] = {
            'changes': {
              'tasks': [
                {
                  'id': 't1',
                  'title': 'Server copy',
                  'created_at': '2026-12-01T00:00:00.000Z',
                  'updated_at': '2026-12-12T09:30:00.000Z',
                  'version': 6,
                  'deleted': 0,
                }
              ],
            },
            'serverTimestamp': '2026-12-12T10:00:00.000Z',
          };
        }
      });

      await sync.sync();
      expect(db.pendingCount, 1, reason: 'the row stays queued for a retry');
      expect(repos.task('t1')!.title, 'Local newer',
          reason: 'a queued row must never be overwritten by a pull');
    });

    test('keeps the local row when the server version is older', () async {
      repos.saveTask(Task(
        id: 't1',
        title: 'Local wins',
        createdAt: '2026-12-10T00:00:00.000Z',
        updatedAt: '2026-12-12T09:00:00.000Z',
        version: 9,
      ));
      // saveTask() bumps the version on every edit — read the real value.
      final localVersion = repos.task('t1')!.version;
      // Drain the queue so the pull rule is what decides.
      server((req, res) {
        if (req['action'] == 'push') {
          res['data'] = {'applied': 1, 'rejected': <Object>[]};
        }
        if (req['action'] == 'pull') {
          res['data'] = {
            'changes': {
              'tasks': [
                {
                  'id': 't1',
                  'title': 'Stale server copy',
                  'created_at': '2026-12-01T00:00:00.000Z',
                  'updated_at': '2026-12-01T00:00:00.000Z',
                  'version': 3,
                  'deleted': 0,
                }
              ],
            },
            'serverTimestamp': '2026-12-12T10:00:00.000Z',
          };
        }
      });

      await sync.sync();
      expect(repos.task('t1')!.title, 'Local wins');
      expect(repos.task('t1')!.version, localVersion);
    });

    test('server version wins when it is newer and nothing is queued',
        () async {
      repos.saveTask(Task(
        id: 't1',
        title: 'Old local',
        createdAt: '2026-12-01T00:00:00.000Z',
        updatedAt: '2026-12-01T00:00:00.000Z',
        version: 2,
      ));
      db.markSynced(db.pendingSync().first['id'] as int);

      server((req, res) {
        if (req['action'] == 'pull') {
          res['data'] = {
            'changes': {
              'tasks': [
                {
                  'id': 't1',
                  'title': 'Newer server copy',
                  'created_at': '2026-12-01T00:00:00.000Z',
                  'updated_at': '2026-12-12T08:00:00.000Z',
                  'version': 7,
                  'deleted': 0,
                }
              ],
            },
            'serverTimestamp': '2026-12-12T10:00:00.000Z',
          };
        }
      });

      await sync.sync();
      expect(repos.task('t1')!.title, 'Newer server copy');
      expect(repos.task('t1')!.version, 7);
    });

    test('drops rows the server marks deleted', () async {
      repos.saveTask(Task(
        id: 't1',
        title: 'Doomed',
        createdAt: '2026-12-01T00:00:00.000Z',
        updatedAt: '2026-12-01T00:00:00.000Z',
        version: 1,
      ));
      db.markSynced(db.pendingSync().first['id'] as int);

      server((req, res) {
        if (req['action'] == 'pull') {
          res['data'] = {
            'changes': {
              'tasks': [
                {
                  'id': 't1',
                  'title': 'Doomed',
                  'created_at': '2026-12-01T00:00:00.000Z',
                  'updated_at': '2026-12-12T08:00:00.000Z',
                  'version': 5,
                  'deleted': 1,
                }
              ],
            },
            'serverTimestamp': '2026-12-12T10:00:00.000Z',
          };
        }
      });

      await sync.sync();
      expect(repos.tasks(), isEmpty);
      expect(repos.tasks(includeDeleted: true).single.deleted, isTrue);
    });

    test('ignores unknown server-side columns', () async {
      server((req, res) {
        if (req['action'] == 'pull') {
          res['data'] = {
            'changes': {
              'tasks': [
                {
                  'id': 'srv-x',
                  'title': 'X',
                  'created_at': '2026-12-11T00:00:00.000Z',
                  'updated_at': '2026-12-11T09:00:00.000Z',
                  'version': 1,
                  'deleted': 0,
                  'some_future_column': 'must be ignored',
                }
              ],
            },
            'serverTimestamp': '2026-12-12T10:00:00.000Z',
          };
        }
      });

      await sync.sync();
      expect(repos.task('srv-x'), isNotNull);
    });
  });

  group('conflicts', () {
    test('a newer server copy replaces local and is recorded', () async {
      repos.saveTask(Task(
        id: 't1',
        title: 'Edited here',
        createdAt: '2026-12-01T00:00:00.000Z',
        updatedAt: '2026-12-10T00:00:00.000Z',
        version: 4,
      ));
      // saveTask() bumps the version — the server copy must match it and
      // carry a *different* (newer) timestamp to reach the conflict branch.
      final localVersion = repos.task('t1')!.version;
      db.markSynced(db.pendingSync().first['id'] as int);

      server((req, res) {
        if (req['action'] == 'pull') {
          res['data'] = {
            'changes': {
              'tasks': [
                {
                  'id': 't1',
                  'title': 'Edited elsewhere',
                  'created_at': '2026-12-01T00:00:00.000Z',
                  // Same version, different timestamp -> conflict branch.
                  'updated_at': '2099-01-01T00:00:00.000Z',
                  'version': localVersion,
                  'deleted': 0,
                }
              ],
            },
            'serverTimestamp': '2026-12-12T10:00:00.000Z',
          };
        }
      });

      await sync.sync();

      expect(repos.task('t1')!.title, 'Edited elsewhere');
      expect(sync.conflicts(), hasLength(1));
      expect(sync.conflicts().first.table, 'tasks');
      expect(sync.conflicts().first.id, 't1');
    });
  });

  group('status and auto sync', () {
    test('starts idle with an empty queue', () {
      expect(sync.status.phase, SyncPhase.idle);
      expect(sync.status.pendingCount, 0);
      expect(sync.autoSync, isFalse);
    });

    test('setAutoSync persists the setting', () {
      sync.setAutoSync(true);
      expect(sync.autoSync, isTrue);
      expect(db.getSetting('auto_sync'), '1');
      sync.setAutoSync(false);
      expect(db.getSetting('auto_sync'), '0');
    });

    test('a second sync while busy is ignored', () async {
      server((req, res) {
        if (req['action'] == 'push') {
          res['data'] = {'applied': 0, 'rejected': <Object>[]};
        }
      });
      final a = sync.sync();
      final b = await sync.sync(); // should return immediately
      expect(b.busy || b.phase == SyncPhase.idle, isTrue);
      await a;
    });
  });

  group('ApiClient', () {
    test('reports a clear error when no endpoint is configured', () async {
      final client = ApiClient(endpoint: '');
      await expectLater(
        client.call('ping'),
        throwsA(isA<ApiException>()
            .having((e) => e.code, 'code', 'not_configured')),
      );
      client.dispose();
    });

    test('maps a success:false body onto ApiResult.error', () async {
      final client = ApiClient(
        httpClient: MockClient((_) async => http.Response(
              jsonEncode({
                'success': false,
                'error': {'code': 'rate_limited', 'message': 'slow down'},
              }),
              200,
            )),
        endpoint: 'https://example.test/exec',
        readAccessToken: () async => null,
        readDeviceId: () async => 'd',
      );
      final r = await client.call('ping', withAuth: false);
      expect(r.success, isFalse);
      expect(r.error?.code, 'rate_limited');
      expect(r.error?.isRateLimited, isTrue);
      client.dispose();
    });

    test('treats a non-JSON body as a bad response', () async {
      final client = ApiClient(
        httpClient: MockClient((_) async => http.Response('<html>nope</html>', 200)),
        endpoint: 'https://example.test/exec',
        readAccessToken: () async => null,
        readDeviceId: () async => 'd',
      );
      final r = await client.call('ping', withAuth: false);
      expect(r.success, isFalse);
      expect(r.error?.code, 'bad_response');
      expect(r.error?.message, contains('پاسخ نامعتبر'));
      client.dispose();
    });
  });
}
