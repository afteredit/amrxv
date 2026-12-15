import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:amir_os/core/formatters.dart';
import 'package:amir_os/data/database.dart';
import 'package:amir_os/data/models.dart';
import 'package:amir_os/data/repositories.dart';

void main() {
  late AppDatabase db;
  late Repositories repos;

  setUp(() {
    db = AppDatabase.forTesting(sqlite3.openInMemory());
    repos = Repositories(db);
  });

  tearDown(() {
    AppDatabase.close();
  });

  Task makeTask({
    String id = 't1',
    String title = 'Task one',
    String status = 'todo',
    String? dueDate,
    String? projectId,
    int priority = 1,
    bool deleted = false,
  }) =>
      Task(
        id: id,
        title: title,
        status: status,
        dueDate: dueDate,
        projectId: projectId,
        priority: priority,
        createdAt: '2026-12-01T00:00:00.000Z',
        updatedAt: '2026-12-01T00:00:00.000Z',
        deleted: deleted,
      );

  group('schema', () {
    test('creates every core table', () {
      final tables = db
          .select("SELECT name FROM sqlite_master WHERE type='table'")
          .map((r) => r['name'])
          .toSet();
      for (final t in [
        'settings',
        'projects',
        'tasks',
        'notes',
        'events',
        'accounts',
        'transactions',
        'contacts',
        'notifications',
        'sync_queue',
        'sync_state',
      ]) {
        expect(tables, contains(t), reason: 'missing table $t');
      }
    });

    test('is idempotent', () {
      AppDatabase.close();
      final again = AppDatabase.forTesting(sqlite3.openInMemory());
      expect(again.select('SELECT COUNT(*) c FROM tasks').first['c'], 0);
    });
  });

  group('tasks', () {
    test('save then read', () {
      repos.saveTask(makeTask());
      final list = repos.tasks();
      expect(list, hasLength(1));
      expect(list.first.title, 'Task one');
      expect(repos.task('t1')?.id, 't1');
      expect(repos.task('missing'), isNull);
    });

    test('save bumps version and enqueues a sync operation', () {
      repos.saveTask(makeTask());
      // saveTask() bumps the revision counter on every write.
      expect(repos.task('t1')!.version, 2);
      expect(db.pendingCount, 1);

      repos.saveTask(repos.task('t1')!..title = 'Changed');
      expect(repos.task('t1')!.version, 3);
      expect(db.pendingCount, 1, reason: 'same entity+op is deduplicated');
      expect(repos.task('t1')!.title, 'Changed');
    });

    test('soft delete keeps the row but hides it', () {
      repos.saveTask(makeTask());
      repos.deleteTask(repos.task('t1')!);

      expect(repos.tasks(), isEmpty);
      expect(repos.tasks(includeDeleted: true), hasLength(1));
      expect(repos.tasks(includeDeleted: true).first.deleted, isTrue);
      expect(db.pendingCount, 1);
      expect(db.pendingSync().first['op'], 'delete');
    });

    test('filters by status, project, due date and search', () {
      repos.saveTask(makeTask(id: 'a', status: 'todo', dueDate: '2026-12-12'));
      repos.saveTask(
          makeTask(id: 'b', status: 'done', title: 'Groceries', priority: 3));
      repos.saveTask(makeTask(id: 'c', status: 'todo', projectId: 'p9'));

      expect(repos.tasks(status: 'todo'), hasLength(2));
      expect(repos.tasks(status: 'done'), hasLength(1));
      expect(repos.tasks(projectId: 'p9').single.id, 'c');
      expect(repos.tasks(dueDate: '2026-12-12').single.id, 'a');
      expect(repos.tasks(search: 'grocer').single.id, 'b');
      expect(repos.tasks(search: 'nothing'), isEmpty);
    });

    test('tasksByDate matches due, start or creation date and sorts by time',
        () {
      repos.saveTask(makeTask(id: 'late', dueDate: '2026-12-12')
        ..scheduledTime = '18:00');
      repos.saveTask(makeTask(id: 'early', dueDate: '2026-12-12')
        ..scheduledTime = '09:00');
      repos.saveTask(makeTask(id: 'other', dueDate: '2026-12-13'));

      final list = repos.tasksByDate('2026-12-12');
      expect(list.map((t) => t.id), ['early', 'late']);
    });
  });

  group('projects', () {
    test('save, list ordered by status, delete', () {
      repos.saveProject(Project(
        id: 'p1',
        name: 'AFTER EDIT',
        status: 'active',
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ));
      repos.saveProject(Project(
        id: 'p2',
        name: 'Old',
        status: 'done',
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ));

      final all = repos.projects();
      expect(all.map((p) => p.id), ['p1', 'p2'], reason: 'active comes first');
      expect(repos.projects(status: 'done').single.id, 'p2');

      repos.deleteProject(repos.project('p2')!);
      expect(repos.projects().single.id, 'p1');
    });
  });

  group('notes', () {
    test('search covers title, body and tags', () {
      repos.saveNote(Note(
        id: 'n1',
        title: 'Idea',
        body: 'about routing',
        tags: 'alpha,beta',
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ));
      expect(repos.notes(search: 'rout').single.id, 'n1');
      expect(repos.notes(search: 'beta').single.id, 'n1');
      expect(repos.notes(search: 'zzz'), isEmpty);
      expect(repos.notes(folder: 'general'), hasLength(1));
      expect(repos.notes(folder: 'journal'), isEmpty);
    });
  });

  group('finance', () {
    setUp(() {
      repos.saveTransaction(Transaction(
        id: 'x1',
        type: 'expense',
        amount: 100,
        category: 'food',
        occurredAt: '2026-12-01',
        createdAt: '2026-12-01T00:00:00.000Z',
        updatedAt: '2026-12-01T00:00:00.000Z',
      ));
      repos.saveTransaction(Transaction(
        id: 'x2',
        type: 'expense',
        amount: 50,
        category: 'transport',
        occurredAt: '2026-12-05',
        createdAt: '2026-12-05T00:00:00.000Z',
        updatedAt: '2026-12-05T00:00:00.000Z',
      ));
      repos.saveTransaction(Transaction(
        id: 'x3',
        type: 'income',
        amount: 1000,
        category: 'salary',
        occurredAt: '2026-12-10',
        createdAt: '2026-12-10T00:00:00.000Z',
        updatedAt: '2026-12-10T00:00:00.000Z',
      ));
      repos.saveTransaction(Transaction(
        id: 'x4',
        type: 'expense',
        amount: 700,
        category: 'food',
        occurredAt: '2026-11-20',
        createdAt: '2026-11-20T00:00:00.000Z',
        updatedAt: '2026-11-20T00:00:00.000Z',
      ));
    });

    test('totals respect the date range', () {
      final dec = repos.totals(from: '2026-12-01', to: '2026-12-31');
      expect(dec.income, 1000);
      expect(dec.expense, 150);

      final nov = repos.totals(from: '2026-11-01', to: '2026-11-30');
      expect(nov.income, 0);
      expect(nov.expense, 700);

      final all = repos.totals();
      expect(all.income, 1000);
      expect(all.expense, 850);
    });

    test('expenseByCategory aggregates only expenses in range', () {
      final byCat = repos.expenseByCategory(from: '2026-12-01', to: '2026-12-31');
      expect(byCat.first.category, 'food');
      expect(byCat.first.amount, 100);
      expect(byCat.last.category, 'transport');
      expect(byCat.last.amount, 50);
    });

    test('expenseByDay returns a daily series', () {
      final days = repos.expenseByDay(from: '2026-12-01', to: '2026-12-31');
      expect(days.map((d) => d.date), ['2026-12-01', '2026-12-05']);
      expect(days.first.amount, 100);
    });

    test('filters by type, category and search', () {
      expect(repos.transactions(type: 'income'), hasLength(1));
      expect(repos.transactions(category: 'food'), hasLength(2));
      expect(repos.transactions(search: 'salary'), hasLength(1));
      expect(repos.transactions(from: '2026-12-01'), hasLength(3));
    });

    test('delete hides a transaction from totals', () {
      repos.deleteTransaction(repos.transactionById('x1')!);
      final dec = repos.totals(from: '2026-12-01', to: '2026-12-31');
      expect(dec.expense, 50);
      expect(repos.transactions(), hasLength(3),
          reason: 'three of the four survive the soft delete');
      expect(repos.transactions(includeDeleted: true), hasLength(4));
    });
  });

  group('contacts', () {
    test('search and category filter', () {
      repos.saveContact(Contact(
        id: 'c1',
        name: 'Sara',
        phone: '0912',
        category: 'business',
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ));
      expect(repos.contacts(category: 'business'), hasLength(1));
      expect(repos.contacts(search: 'sara').single.id, 'c1');
      expect(repos.contacts(search: '0912').single.id, 'c1');
      expect(repos.contacts(search: 'zzz'), isEmpty);
    });
  });

  group('notifications', () {
    test('unread count and mark-read enqueue a sync op', () {
      repos.addNotification(AppNotification(
        id: 'n1',
        kind: 'system',
        title: 'One',
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ));
      repos.addNotification(AppNotification(
        id: 'n2',
        kind: 'reminder',
        title: 'Two',
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ));
      expect(repos.unreadCount(), 2);

      repos.markNotificationRead('n1');
      expect(repos.unreadCount(), 1);
      expect(repos.notifications().firstWhere((n) => n.id == 'n1').isRead,
          isTrue);

      repos.markAllNotificationsRead();
      expect(repos.unreadCount(), 0);
    });
  });

  group('dashboard stats', () {
    test('aggregates today tasks, open tasks, projects and monthly money', () {
      final today = Fmt.isoDate(DateTime.now());
      repos.saveTask(makeTask(id: 'today', dueDate: today));
      repos.saveTask(makeTask(id: 'open'));
      repos.saveTask(makeTask(id: 'done', status: 'done'));
      repos.saveProject(Project(
        id: 'p1',
        name: 'X',
        status: 'active',
        createdAt: '2026-01-01T00:00:00.000Z',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ));
      repos.saveTransaction(Transaction(
        id: 'x1',
        type: 'income',
        amount: 10,
        occurredAt: today,
        createdAt: today,
        updatedAt: today,
      ));
      repos.saveTransaction(Transaction(
        id: 'x2',
        type: 'expense',
        amount: 4,
        occurredAt: today,
        createdAt: today,
        updatedAt: today,
      ));

      final stats = repos.dashboardStats(today);
      expect(stats['tasksToday'], 1);
      expect(stats['openTasks'], 2);
      expect(stats['projectsActive'], 1);
      expect(stats['monthIncome'], 10);
      expect(stats['monthExpense'], 4);
    });
  });

  group('settings and sync state', () {
    test('round-trip key/value pairs', () {
      expect(db.getSetting('auto_sync'), isNull);
      db.setSetting('auto_sync', '1');
      expect(db.getSetting('auto_sync'), '1');
      db.setSetting('auto_sync', '0');
      expect(db.getSetting('auto_sync'), '0');

      db.setSyncState('last_pull_at', '2026-12-12T00:00:00.000Z');
      expect(db.getSyncState('last_pull_at'), '2026-12-12T00:00:00.000Z');
      expect(db.getSyncState('nope'), '');
    });
  });

  group('sync queue', () {
    test('deduplicates by entity+id+op and resets on re-enqueue', () {
      db.enqueue('tasks', 't1', 'upsert', payload: '{"id":"t1"}');
      db.enqueue('tasks', 't1', 'upsert', payload: '{"id":"t1","v":2}');
      expect(db.pendingCount, 1);
      expect(
        (db.pendingSync().first['payload'] as String).contains('"v":2'),
        isTrue,
      );

      db.enqueue('tasks', 't2', 'delete');
      expect(db.pendingCount, 2);
      expect(db.pendingSync().map((r) => r['entity_id']), ['t1', 't2']);
    });

    test('markSynced removes, markSyncError retries then drops', () {
      db.enqueue('tasks', 't1', 'upsert');
      final id = db.pendingSync().first['id'] as int;

      db.markSyncError(id, 'timeout: x', retry: true);
      expect(db.pendingCount, 1);
      var row = db.pendingSync().first;
      expect(row['attempts'], 1);
      expect(row['last_error'], 'timeout: x');

      db.markSyncError(id, 'validation: bad', retry: false);
      expect(db.pendingCount, 0);

      db.enqueue('tasks', 't3', 'upsert');
      db.markSynced(db.pendingSync().first['id'] as int);
      expect(db.pendingCount, 0);
    });
  });

  group('transactions boundaries', () {
    test('a failed callback rolls the write back', () {
      repos.saveTask(makeTask());
      expect(
        () => db.transaction(() {
          repos.saveTask(makeTask(id: 't2', title: 'Second'));
          throw StateError('boom');
        }),
        throwsStateError,
      );
      expect(repos.tasks(), hasLength(1), reason: 't2 must be rolled back');
    });
  });
}
