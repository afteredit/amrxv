import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';

import 'models.dart';

/// Local SQLite store — the offline source of truth.
///
/// Both the Android and Windows apps talk to this same schema. Every table
/// carries `created_at`, `updated_at`, `version`, `deleted` so the sync
/// engine can reconcile with Google Sheets without losing writes.
class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static AppDatabase? _instance;

  static AppDatabase get instance {
    final inst = _instance;
    if (inst == null) {
      throw StateError('AppDatabase.open() must be called before use');
    }
    return inst;
  }

  /// Opens (and migrates) the database at the platform-appropriate location.
  static Future<AppDatabase> open({String? debugPath}) async {
    if (_instance != null) return _instance!;
    String path;
    if (debugPath != null) {
      path = debugPath;
    } else {
      // On Android prefer the databases dir; elsewhere app-support dir.
      try {
        if (Platform.isAndroid) {
          final dirs = await getExternalStorageDirectory();
          path = p.join(
              dirs?.path ?? (await getApplicationDocumentsDirectory()).path,
              'amir_os',
              'amir_os.db');
        } else {
          final dir = await getApplicationSupportDirectory();
          path = p.join(dir.path, 'amir_os.db');
        }
      } catch (_) {
        final tmp = Directory.systemTemp.createTempSync('amir_os');
        path = p.join(tmp.path, 'amir_os.db');
      }
    }
    Directory(p.dirname(path)).createSync(recursive: true);

    // Ensure a bundled sqlite3 is available on Android (older OS versions).
    try {
      await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
    } catch (_) {
      // Not fatal: system sqlite may already be usable.
    }

    final db = sqlite3.open(path);
    db.execute('PRAGMA foreign_keys = ON;');
    db.execute('PRAGMA journal_mode = WAL;');
    _migrate(db);
    _instance = AppDatabase._(db);
    return _instance!;
  }

  /// In-memory instance for unit tests.
  static AppDatabase forTesting(Database db) {
    _migrate(db);
    final inst = AppDatabase._(db);
    _instance = inst;
    return inst;
  }

  static void close() {
    _instance?._db.dispose();
    _instance = null;
  }

  static void _migrate(Database db) {
    db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT
      );
    ''');

    db.execute('''
      CREATE TABLE IF NOT EXISTS projects (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT DEFAULT '',
        objective TEXT DEFAULT '',
        budget REAL DEFAULT 0,
        currency TEXT DEFAULT 'IRR',
        status TEXT DEFAULT 'active',
        progress INTEGER DEFAULT 0,
        start_date TEXT,
        due_date TEXT,
        color TEXT DEFAULT '#D32F2F',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');

    db.execute('''
      CREATE TABLE IF NOT EXISTS tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        notes TEXT DEFAULT '',
        project_id TEXT,
        category TEXT DEFAULT 'personal',
        priority INTEGER DEFAULT 1,
        status TEXT DEFAULT 'todo',
        start_date TEXT,
        due_date TEXT,
        scheduled_time TEXT,
        recurring TEXT,
        parent_id TEXT,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');
    db.execute(
        'CREATE INDEX IF NOT EXISTS idx_tasks_project ON tasks(project_id);');
    db.execute(
        'CREATE INDEX IF NOT EXISTS idx_tasks_due ON tasks(due_date);');

    db.execute('''
      CREATE TABLE IF NOT EXISTS notes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT DEFAULT '',
        folder TEXT DEFAULT 'general',
        tags TEXT DEFAULT '',
        pinned INTEGER DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');

    db.execute('''
      CREATE TABLE IF NOT EXISTS events (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        start_at TEXT NOT NULL,
        end_at TEXT,
        all_day INTEGER DEFAULT 0,
        location TEXT DEFAULT '',
        category TEXT DEFAULT 'personal',
        reminder_at TEXT,
        notes TEXT DEFAULT '',
        project_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');
    db.execute('CREATE INDEX IF NOT EXISTS idx_events_start ON events(start_at);');

    db.execute('''
      CREATE TABLE IF NOT EXISTS accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        kind TEXT DEFAULT 'cash',
        opening_balance REAL DEFAULT 0,
        currency TEXT DEFAULT 'IRR',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');

    db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        category TEXT DEFAULT 'general',
        account_id TEXT,
        project_id TEXT,
        description TEXT DEFAULT '',
        occurred_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');
    db.execute('CREATE INDEX IF NOT EXISTS idx_tx_occurred ON transactions(occurred_at);');

    db.execute('''
      CREATE TABLE IF NOT EXISTS contacts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT DEFAULT '',
        email TEXT DEFAULT '',
        category TEXT DEFAULT 'personal',
        notes TEXT DEFAULT '',
        last_contact_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');

    db.execute('''
      CREATE TABLE IF NOT EXISTS notifications (
        id TEXT PRIMARY KEY,
        kind TEXT DEFAULT 'system',
        title TEXT NOT NULL,
        body TEXT DEFAULT '',
        ref_type TEXT,
        ref_id TEXT,
        scheduled_at TEXT,
        read_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');

    db.execute('''
      CREATE TABLE IF NOT EXISTS goals (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        horizon TEXT DEFAULT 'mid',      -- short | mid | long
        category TEXT DEFAULT 'personal',
        status TEXT DEFAULT 'active',    -- active | paused | done | dropped
        progress INTEGER DEFAULT 0,      -- 0..100
        due_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');
    db.execute(
        'CREATE INDEX IF NOT EXISTS idx_goals_status ON goals(status);');

    db.execute('''
      CREATE TABLE IF NOT EXISTS habits (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        frequency TEXT DEFAULT 'daily',  -- daily | weekly | monthly
        target INTEGER DEFAULT 1,        -- completions per period
        streak INTEGER DEFAULT 0,
        best_streak INTEGER DEFAULT 0,
        last_done_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');

    // Per-day habit check-ins. Device-local on purpose: the backend has no
    // column for it, so this table is never enqueued. Streak counters on
    // `habits` are what sync.
    db.execute('''
      CREATE TABLE IF NOT EXISTS habit_logs (
        id TEXT PRIMARY KEY,
        habit_id TEXT NOT NULL,
        day TEXT NOT NULL,               -- yyyy-MM-dd
        created_at TEXT NOT NULL,
        UNIQUE(habit_id, day)
      );
    ''');
    db.execute(
        'CREATE INDEX IF NOT EXISTS idx_habit_logs_day ON habit_logs(day);');

    db.execute('''
      CREATE TABLE IF NOT EXISTS health_logs (
        id TEXT PRIMARY KEY,
        day TEXT NOT NULL,               -- yyyy-MM-dd
        metric TEXT NOT NULL,            -- sleep | weight | stress | energy | ...
        value REAL NOT NULL,
        note TEXT DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER DEFAULT 1,
        deleted INTEGER DEFAULT 0
      );
    ''');
    db.execute(
        'CREATE INDEX IF NOT EXISTS idx_health_metric_day '
        'ON health_logs(metric, day);');

    // Offline mutation queue — every local write is enqueued here and pushed
    // to the Apps Script backend when connectivity allows.
    db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        op TEXT NOT NULL,          -- upsert | delete
        payload TEXT,              -- JSON snapshot of the record
        created_at TEXT NOT NULL,
        attempts INTEGER DEFAULT 0,
        last_error TEXT,
        UNIQUE(entity, entity_id, op)
      );
    ''');

    // Key/value sync metadata (last_pull_at, device_id, ...).
    db.execute('''
      CREATE TABLE IF NOT EXISTS sync_state (
        key TEXT PRIMARY KEY,
        value TEXT
      );
    ''');
  }

  // ------------------------------------------------------------ helpers

  List<Map<String, Object?>> select(String sql,
      [List<Object?> params = const []]) {
    final stmt = _db.select(sql, params);
    return stmt.map((r) => Map<String, Object?>.from(r)).toList();
  }

  void execute(String sql, [List<Object?> params = const []]) {
    _db.execute(sql, params);
  }

  /// Runs [fn] inside a SQLite transaction, rolling back on any throw.
  /// `package:sqlite3` exposes no helper, so drive BEGIN/COMMIT/ROLLBACK
  /// directly. A nested call joins the outer transaction.
  T transaction<T>(T Function() fn) {
    if (_db.autocommit) {
      _db.execute('BEGIN');
      try {
        final result = fn();
        _db.execute('COMMIT');
        return result;
      } catch (e) {
        try {
          if (!_db.autocommit) _db.execute('ROLLBACK');
        } catch (_) {
          // A failed rollback must not mask the original error.
        }
        rethrow;
      }
    }
    return fn();
  }

  // ------------------------------------------------------------ settings

  String? getSetting(String key) {
    final rows =
        select('SELECT value FROM settings WHERE key = ?', [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  void setSetting(String key, String value) {
    _db.execute(
      'INSERT INTO settings(key, value) VALUES(?, ?) '
      'ON CONFLICT(key) DO UPDATE SET value = excluded.value',
      [key, value],
    );
  }

  String getSyncState(String key) {
    final rows =
        select('SELECT value FROM sync_state WHERE key = ?', [key]);
    if (rows.isEmpty) return '';
    return rows.first['value'] as String? ?? '';
  }

  void setSyncState(String key, String value) {
    _db.execute(
      'INSERT INTO sync_state(key, value) VALUES(?, ?) '
      'ON CONFLICT(key) DO UPDATE SET value = excluded.value',
      [key, value],
    );
  }

  // ------------------------------------------------------------ generic

  /// Insert or replace a row built from [row] (must contain `id`).
  void upsert(String table, Map<String, Object?> row) {
    final keys = row.keys.toList();
    final cols = keys.join(', ');
    final placeholders = List.filled(keys.length, '?').join(', ');
    final updates = keys
        .where((k) => k != 'id')
        .map((k) => '$k = excluded.$k')
        .join(', ');
    _db.execute(
      'INSERT OR REPLACE INTO $table ($cols) VALUES ($placeholders) '
      'ON CONFLICT(id) DO UPDATE SET $updates',
      keys.map((k) => row[k]).toList(),
    );
  }

  /// Enqueue a mutation for background synchronization.
  /// Queues one outbound operation.
  ///
  /// At most one operation is kept per record: the newest state wins, so
  /// create-then-delete before a sync leaves a single `delete` behind instead
  /// of a pointless upsert + delete pair. Callers already wrap this in a
  /// transaction, so the delete/insert pair is atomic.
  void enqueue(String entity, String entityId, String op,
      {String? payload}) {
    _db.execute('DELETE FROM sync_queue WHERE entity = ? AND entity_id = ?',
        [entity, entityId]);
    _db.execute(
      '''
      INSERT INTO sync_queue(entity, entity_id, op, payload, created_at)
      VALUES(?, ?, ?, ?, ?)
      ''',
      [entity, entityId, op, payload, nowIso()],
    );
  }

  List<Map<String, Object?>> pendingSync({int limit = 100}) =>
      select('SELECT * FROM sync_queue ORDER BY id ASC LIMIT ?', [limit]);

  void markSynced(int queueId) =>
      execute('DELETE FROM sync_queue WHERE id = ?', [queueId]);

  void markSyncError(int queueId, String error, {required bool retry}) {
    if (retry) {
      execute(
          'UPDATE sync_queue SET attempts = attempts + 1, last_error = ? '
          'WHERE id = ?',
          [error, queueId]);
    } else {
      execute('DELETE FROM sync_queue WHERE id = ?', [queueId]);
    }
  }

  int get pendingCount =>
      (select('SELECT COUNT(*) AS c FROM sync_queue').first['c'] as int?) ?? 0;
}
