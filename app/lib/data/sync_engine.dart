import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'database.dart';
import 'models.dart';
import 'repositories.dart';

enum SyncPhase { idle, pushing, pulling, applying, error }

class SyncStatus {
  SyncStatus({
    this.phase = SyncPhase.idle,
    this.pendingCount = 0,
    this.lastSyncAt,
    this.lastError,
    this.serverReachable = false,
  });

  final SyncPhase phase;
  final int pendingCount;
  final DateTime? lastSyncAt;
  final String? lastError;
  final bool serverReachable;

  bool get busy =>
      phase == SyncPhase.pushing ||
      phase == SyncPhase.pulling ||
      phase == SyncPhase.applying;

  SyncStatus copyWith({
    SyncPhase? phase,
    int? pendingCount,
    DateTime? lastSyncAt,
    String? lastError,
    bool? serverReachable,
  }) =>
      SyncStatus(
        phase: phase ?? this.phase,
        pendingCount: pendingCount ?? this.pendingCount,
        lastSyncAt: lastSyncAt ?? this.lastSyncAt,
        lastError: lastError,
        serverReachable: serverReachable ?? this.serverReachable,
      );
}

/// Offline-first sync: push the local mutation queue, then pull rows changed
/// since the last pull, reconciling by `version`/`updatedAt`.
class SyncEngine extends ChangeNotifier {
  SyncEngine({
    required this.api,
    required this.db,
    required this.repos,
  });

  final ApiClient api;
  final AppDatabase db;
  final Repositories repos;

  SyncStatus _status = SyncStatus();
  SyncStatus get status => _status;

  Timer? _autoTimer;
  bool _autoSync = false;
  bool get autoSync => _autoSync;

  static const _entities = [
    'tasks',
    'projects',
    'notes',
    'events',
    'accounts',
    'transactions',
    'contacts',
    'notifications',
    'goals',
    'habits',
    'health_logs',
  ];

  static const _tables = <String, String>{
    'tasks': 'tasks',
    'projects': 'projects',
    'notes': 'notes',
    'events': 'events',
    'accounts': 'accounts',
    'transactions': 'transactions',
    'contacts': 'contacts',
    'notifications': 'notifications',
    'goals': 'goals',
    'habits': 'habits',
    'health_logs': 'health_logs',
  };

  void _emit(SyncStatus s) {
    _status = s;
    notifyListeners();
  }

  /// Enables periodic sync every [minutes] (default 5).
  void setAutoSync(bool enabled, {int minutes = 5}) {
    _autoSync = enabled;
    _autoTimer?.cancel();
    if (enabled) {
      _autoTimer = Timer.periodic(Duration(minutes: minutes), (_) {
        unawaited(sync(manual: false));
      });
    }
    db.setSetting('auto_sync', enabled ? '1' : '0');
    notifyListeners();
  }

  void loadAutoSync() {
    setAutoSync(db.getSetting('auto_sync') == '1');
  }

  /// One full sync cycle. Never throws — failures land in [SyncStatus.lastError].
  Future<SyncStatus> sync({bool manual = true}) async {
    if (_status.busy) return _status;

    _emit(SyncStatus(
      phase: SyncPhase.pushing,
      pendingCount: db.pendingCount,
      lastSyncAt: _status.lastSyncAt,
      serverReachable: _status.serverReachable,
    ));

    try {
      final pushed = await _push();
      _emit(SyncStatus(
        phase: SyncPhase.pulling,
        pendingCount: db.pendingCount,
        serverReachable: true,
        lastSyncAt: _status.lastSyncAt,
      ));

      final pulled = await _pull();
      final now = DateTime.now();
      db.setSyncState('last_sync_at', now.toUtc().toIso8601String());

      _emit(SyncStatus(
        phase: SyncPhase.idle,
        pendingCount: db.pendingCount,
        lastSyncAt: now,
        serverReachable: true,
      ));
      if (manual) {
        debugPrint('[sync] cycle done: pushed=$pushed pulled=$pulled');
      }
    } on ApiException catch (e) {
      _emit(SyncStatus(
        phase: SyncPhase.error,
        pendingCount: db.pendingCount,
        lastSyncAt: _status.lastSyncAt,
        lastError: e.message,
        serverReachable: !e.code.contains('network') && !e.code.contains('timeout'),
      ));
    } catch (e) {
      _emit(SyncStatus(
        phase: SyncPhase.error,
        pendingCount: db.pendingCount,
        lastSyncAt: _status.lastSyncAt,
        lastError: 'خطای غیرمنتظره همگام‌سازی: $e',
        serverReachable: false,
      ));
    }
    return _status;
  }

  // ---------------------------------------------------------------- push

  Future<int> _push() async {
    final batch = db.pendingSync(limit: 200);
    if (batch.isEmpty) return 0;

    // Group consecutive rows of the same entity into one request.
    final grouped = <String, List<Map<String, Object?>>>{};
    for (final row in batch) {
      final entity = row['entity'] as String;
      grouped.putIfAbsent(entity, () => []).add(row);
    }

    var pushed = 0;
    for (final entry in grouped.entries) {
      final items = entry.value;
      final operations = <Map<String, Object?>>[];
      final queueIds = <int>[];
      for (final item in items) {
        final op = item['op'] as String;
        final payloadRaw = item['payload'] as String?;
        Object? payload;
        if (payloadRaw != null && payloadRaw.isNotEmpty) {
          try {
            payload = jsonDecode(payloadRaw);
          } catch (_) {
            payload = null;
          }
        }
        operations.add({
          'op': op,
          'entityId': item['entity_id'] as String,
          'payload': payload,
        });
        queueIds.add(item['id'] as int);
      }

      final result = await api.call('push', payload: {
        'entity': entry.key,
        'operations': operations,
      });

      if (result.success) {
        // The server reports per-item failures without failing the batch, so
        // valid rows in the same request still land.
        final rejectedIds = _rejectedIds(result.data);
        for (var i = 0; i < items.length; i++) {
          final queueId = queueIds[i];
          final entityId = items[i]['entity_id'] as String? ?? '';
          final rejection = rejectedIds[entityId];
          if (rejection == null) {
            db.markSynced(queueId);
            pushed++;
          } else {
            final permanent = rejection.$1 == 'validation' ||
                rejection.$1 == 'not_found';
            db.markSyncError(
              queueId,
              '${rejection.$1}: ${rejection.$2}',
              retry: !permanent,
            );
          }
        }
        continue;
      }

      final err = result.error;
      if (err == null) continue;
      if (err.isAuth) {
        throw ApiException(err.code, err.message);
      }
      // Whole-request failures (rate limit, server error) keep every row and
      // are retried on the next cycle.
      for (final id in queueIds) {
        db.markSyncError(id, '${err.code}: ${err.message}', retry: true);
      }
      throw ApiException(err.code, err.message);
    }
    return pushed;
  }

  /// entityId -> (code, message) for items the server refused.
  Map<String, (String, String)> _rejectedIds(Object? data) {
    final out = <String, (String, String)>{};
    if (data is! Map<String, Object?>) return out;
    final list = data['rejected'];
    if (list is! List) return out;
    for (final raw in list) {
      if (raw is! Map) continue;
      final id = raw['entityId'];
      if (id is! String || id.isEmpty) continue;
      out[id] = (
        raw['code'] as String? ?? 'server_error',
        raw['message'] as String? ?? 'رد شد',
      );
    }
    return out;
  }

  // ---------------------------------------------------------------- pull

  Future<int> _pull() async {
    final since = db.getSyncState('last_pull_at');
    final result = await api.call('pull', payload: {
      'entities': _entities,
      'since': since,
      'limit': 500,
    });

    if (!result.success) {
      final err = result.error;
      if (err != null && err.isAuth) throw ApiException(err.code, err.message);
      if (err != null) throw ApiException(err.code, err.message);
      return 0;
    }

    final data = result.data;
    if (data is! Map<String, Object?>) return 0;

    var applied = 0;
    var serverTs = since;
    _emit(_status.copyWith(phase: SyncPhase.applying));

    final changes = data['changes'];
    if (changes is Map<String, Object?>) {
      for (final entity in changes.keys) {
        final table = _tables[entity];
        if (table == null) continue;
        final rows = changes[entity];
        if (rows is! List) continue;
        applied += _applyRows(table, rows);
      }
    }

    final ts = data['serverTimestamp'];
    if (ts is String && ts.isNotEmpty) serverTs = ts;
    if (serverTs.isNotEmpty) db.setSyncState('last_pull_at', serverTs);

    // A pull does not change the outbound queue; refresh the badge.
    _emit(_status.copyWith(
      phase: SyncPhase.idle,
      pendingCount: db.pendingCount,
      serverReachable: true,
      lastError: null,
    ));
    return applied;
  }

  final Map<String, Set<String>> _columnCache = {};

  Set<String> _columnsOf(String table) {
    final cached = _columnCache[table];
    if (cached != null) return cached;
    final cols = db
        .select('PRAGMA table_info($table)')
        .map((r) => r['name'] as String)
        .toSet();
    _columnCache[table] = cols;
    return cols;
  }

  int _applyRows(String table, List<dynamic> rows) {
    var applied = 0;
    final allowed = _columnsOf(table);
    for (final raw in rows) {
      if (raw is! Map<String, Object?>) continue;
      // Drop anything the local schema does not know (server-only columns).
      final row = <String, Object?>{
        for (final e in raw.entries)
          if (allowed.contains(e.key)) e.key: e.value,
      };
      final id = row['id'];
      if (id is! String || id.isEmpty) continue;

      final local = db.select('SELECT * FROM $table WHERE id = ?', [id]);
      if (local.isEmpty) {
        if (row['deleted'] == 1 || row['deleted'] == true) continue;
        db.upsert(table, _normalize(table, row));
        applied++;
        continue;
      }

      final localRow = local.first;
      final localVersion = (localRow['version'] as int?) ?? 1;
      final localUpdated = localRow['updated_at'] as String? ?? '';
      // A row sitting in the outbound queue is newer than anything on the
      // server — keep the local copy until the push lands.
      final queued = db.select(
        'SELECT COUNT(*) AS c FROM sync_queue WHERE entity_id = ? AND entity = ?',
        [id, _tableToEntity(table)],
      );
      if (((queued.first['c'] as int?) ?? 0) > 0) continue;

      final remoteVersion = (row['version'] as num?)?.toInt() ?? 0;
      final remoteUpdated = row['updated_at'] as String? ?? '';

      if (remoteVersion < localVersion) continue;
      if (remoteVersion == localVersion && remoteUpdated.compareTo(localUpdated) <= 0) {
        continue;
      }

      // Conflict: both sides changed since the common ancestor. Server wins
      // the row, but the local snapshot is preserved for the user to review.
      if (remoteVersion == localVersion && remoteUpdated != localUpdated) {
        _stashConflict(table, localRow, row);
      }

      db.upsert(table, _normalize(table, row));
      applied++;
    }
    return applied;
  }

  void _stashConflict(
      String table, Map<String, Object?> local, Map<String, Object?> remote) {
    try {
      db.execute(
        'INSERT OR REPLACE INTO sync_state(key, value) VALUES(?, ?)',
        [
          'conflict:$table:${local['id']}',
          jsonEncode({
            'local': local,
            'remote': remote,
            'detectedAt': nowIso(),
          }),
        ],
      );
      db.enqueue(
        'notifications',
        newId(),
        'upsert',
        payload: jsonEncode(AppNotification(
          id: newId(),
          kind: 'system',
          title: 'تعارض همگام‌سازی',
          body: 'رکورد ${local['id']} در «$table» روی دو دستگاه ویرایش شده بود؛ '
              'نسخه سرور اعمال و نسخه محلی در تنظیمات نگه‌داری شد.',
          createdAt: nowIso(),
          updatedAt: nowIso(),
        ).toRow()),
      );
    } catch (_) {
      // Conflict bookkeeping must never break the pull.
    }
  }

  String _tableToEntity(String table) => table;

  /// Normalizes wire rows: Sheets may hand back booleans/strings.
  Map<String, Object?> _normalize(String table, Map<String, Object?> row) {
    final out = Map<String, Object?>.from(row);
    void boolify(String key) {
      final v = out[key];
      if (v is bool) out[key] = v ? 1 : 0;
      if (v is String) {
        out[key] = (v == 'true' || v == '1') ? 1 : 0;
      }
    }

    if (table == 'tasks') {
      boolify('deleted');
      out['priority'] = (out['priority'] as num?)?.toInt() ?? 1;
      out['version'] = (out['version'] as num?)?.toInt() ?? 1;
    } else if (table == 'notes' || table == 'events' || table == 'accounts' ||
        table == 'transactions' || table == 'contacts' || table == 'projects') {
      boolify('deleted');
      if (table == 'notes') boolify('pinned');
      if (table == 'events') boolify('all_day');
      out['version'] = (out['version'] as num?)?.toInt() ?? 1;
    } else if (table == 'notifications') {
      boolify('deleted');
    } else if (table == 'goals' ||
        table == 'habits' ||
        table == 'health_logs') {
      boolify('deleted');
      out['version'] = (out['version'] as num?)?.toInt() ?? 1;
      if (table == 'goals') {
        out['progress'] = (out['progress'] as num?)?.toInt() ?? 0;
      }
      if (table == 'habits') {
        out['streak'] = (out['streak'] as num?)?.toInt() ?? 0;
        out['best_streak'] = (out['best_streak'] as num?)?.toInt() ?? 0;
        out['target'] = (out['target'] as num?)?.toInt() ?? 1;
      }
      if (table == 'health_logs') {
        out['value'] = (out['value'] as num?)?.toDouble() ?? 0;
      }
    }
    return out;
  }

  /// Conflicts preserved during pull, for the settings page.
  List<({String table, String id, String detectedAt, String local, String remote})>
      conflicts() {
    return db
        .select("SELECT key, value FROM sync_state WHERE key LIKE 'conflict:%'")
        .map((r) {
      final key = r['key'] as String;
      final parts = key.split(':');
      Map<String, Object?> decoded = {};
      try {
        final v = jsonDecode(r['value'] as String? ?? '{}');
        if (v is Map<String, Object?>) decoded = v;
      } catch (_) {}
      final local = decoded['local'];
      final remote = decoded['remote'];
      return (
        table: parts.length > 1 ? parts[1] : '',
        id: parts.length > 2 ? parts[2] : '',
        detectedAt: decoded['detectedAt'] as String? ?? '',
        local: local is Map ? jsonEncode(local) : '',
        remote: remote is Map ? jsonEncode(remote) : '',
      );
    }).toList();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }
}
