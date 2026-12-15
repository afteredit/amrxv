import 'dart:convert';

import 'database.dart';
import 'models.dart';

/// One repository per entity. Every mutation writes to SQLite first and then
/// enqueues a sync operation, so the app keeps working with no network.
class Repositories {
  Repositories(this.db);

  final AppDatabase db;

  // ---------------------------------------------------------------- Tasks

  List<Task> tasks({
    String? status,
    String? projectId,
    String? dueDate,
    String? search,
    bool includeDeleted = false,
  }) {
    final where = <String>[];
    final params = <Object?>[];
    if (!includeDeleted) where.add('deleted = 0');
    if (status != null) {
      where.add('status = ?');
      params.add(status);
    }
    if (projectId != null) {
      where.add('project_id = ?');
      params.add(projectId);
    }
    if (dueDate != null) {
      where.add('due_date = ?');
      params.add(dueDate);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(title LIKE ? OR notes LIKE ?)');
      final q = '%${search.trim()}%';
      params.addAll([q, q]);
    }
    final sql = 'SELECT * FROM tasks '
        '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        "ORDER BY CASE status WHEN 'doing' THEN 0 WHEN 'todo' THEN 1 ELSE 2 END, "
        'priority DESC, '
        'COALESCE(due_date, start_date, created_at) ASC';
    return db
        .select(sql, params)
        .map(Task.fromRow)
        .toList();
  }

  Task? task(String id) {
    final rows =
        db.select('SELECT * FROM tasks WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    return Task.fromRow(rows.first);
  }

  List<Task> tasksByDate(String date) {
    final rows = db.select(
      "SELECT * FROM tasks WHERE deleted = 0 AND "
      "(due_date = ? OR start_date = ? OR "
      "(due_date IS NULL AND start_date IS NULL AND date(created_at) = ?)) "
      'ORDER BY scheduled_time IS NULL, scheduled_time ASC, priority DESC',
      [date, date, date],
    );
    return rows.map(Task.fromRow).toList();
  }

  void saveTask(Task t) {
    t.updatedAt = nowIso();
    t.version += 1;
    db.transaction(() {
      db.upsert('tasks', t.toRow());
      db.enqueue('tasks', t.id, 'upsert', payload: jsonEncode(t.toRow()));
    });
  }

  void deleteTask(Task t) {
    t.deleted = true;
    t.updatedAt = nowIso();
    t.version += 1;
    db.transaction(() {
      db.upsert('tasks', t.toRow());
      db.enqueue('tasks', t.id, 'delete', payload: jsonEncode({'id': t.id}));
    });
  }

  // -------------------------------------------------------------- Projects

  List<Project> projects({String? status, bool includeDeleted = false}) {
    final where = <String>[];
    if (!includeDeleted) where.add('deleted = 0');
    if (status != null) {
      where.add('status = ?');
    }
    final params = status == null ? <Object?>[] : <Object?>[status];
    final sql = 'SELECT * FROM projects '
        '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY CASE status WHEN \'active\' THEN 0 WHEN \'paused\' THEN 1 '
        'ELSE 2 END, created_at DESC';
    return db.select(sql, params).map(Project.fromRow).toList();
  }

  Project? project(String id) {
    final rows =
        db.select('SELECT * FROM projects WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    return Project.fromRow(rows.first);
  }

  void saveProject(Project p) {
    p.updatedAt = nowIso();
    p.version += 1;
    db.transaction(() {
      db.upsert('projects', p.toRow());
      db.enqueue('projects', p.id, 'upsert', payload: jsonEncode(p.toRow()));
    });
  }

  void deleteProject(Project p) {
    p.deleted = true;
    p.updatedAt = nowIso();
    p.version += 1;
    db.transaction(() {
      db.upsert('projects', p.toRow());
      db.enqueue('projects', p.id, 'delete', payload: jsonEncode({'id': p.id}));
    });
  }

  // ----------------------------------------------------------------- Notes

  List<Note> notes({String? folder, String? search, bool includeDeleted = false}) {
    final where = <String>[];
    final params = <Object?>[];
    if (!includeDeleted) where.add('deleted = 0');
    if (folder != null) {
      where.add('folder = ?');
      params.add(folder);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(title LIKE ? OR body LIKE ? OR tags LIKE ?)');
      final q = '%${search.trim()}%';
      params.addAll([q, q, q]);
    }
    final sql = 'SELECT * FROM notes '
        '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY pinned DESC, updated_at DESC';
    return db.select(sql, params).map(Note.fromRow).toList();
  }

  Note? note(String id) {
    final rows = db.select('SELECT * FROM notes WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    return Note.fromRow(rows.first);
  }

  void saveNote(Note n) {
    n.updatedAt = nowIso();
    n.version += 1;
    db.transaction(() {
      db.upsert('notes', n.toRow());
      db.enqueue('notes', n.id, 'upsert', payload: jsonEncode(n.toRow()));
    });
  }

  void deleteNote(Note n) {
    n.deleted = true;
    n.updatedAt = nowIso();
    n.version += 1;
    db.transaction(() {
      db.upsert('notes', n.toRow());
      db.enqueue('notes', n.id, 'delete', payload: jsonEncode({'id': n.id}));
    });
  }

  // --------------------------------------------------------------- Events

  List<CalEvent> events({DateTime? from, DateTime? to, String? search}) {
    final where = <String>['deleted = 0'];
    final params = <Object?>[];
    if (from != null) {
      where.add('start_at >= ?');
      params.add(from.toIso8601String());
    }
    if (to != null) {
      where.add('start_at <= ?');
      params.add(to.toIso8601String());
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(title LIKE ? OR location LIKE ?)');
      final q = '%${search.trim()}%';
      params.addAll([q, q]);
    }
    return db
        .select(
          'SELECT * FROM events WHERE ${where.join(' AND ')} '
          'ORDER BY start_at ASC',
          params,
        )
        .map(CalEvent.fromRow)
        .toList();
  }

  CalEvent? event(String id) {
    final rows = db.select('SELECT * FROM events WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    return CalEvent.fromRow(rows.first);
  }

  void saveEvent(CalEvent e) {
    e.updatedAt = nowIso();
    e.version += 1;
    db.transaction(() {
      db.upsert('events', e.toRow());
      db.enqueue('events', e.id, 'upsert', payload: jsonEncode(e.toRow()));
    });
  }

  void deleteEvent(CalEvent e) {
    e.deleted = true;
    e.updatedAt = nowIso();
    e.version += 1;
    db.transaction(() {
      db.upsert('events', e.toRow());
      db.enqueue('events', e.id, 'delete', payload: jsonEncode({'id': e.id}));
    });
  }

  // ------------------------------------------------------------- Finance

  List<Account> accounts({bool includeDeleted = false}) {
    final sql = 'SELECT * FROM accounts '
        '${includeDeleted ? '' : 'WHERE deleted = 0 '}'
        'ORDER BY name ASC';
    return db.select(sql).map(Account.fromRow).toList();
  }

  Account? account(String id) {
    final rows =
        db.select('SELECT * FROM accounts WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    return Account.fromRow(rows.first);
  }

  void saveAccount(Account a) {
    a.updatedAt = nowIso();
    a.version += 1;
    db.transaction(() {
      db.upsert('accounts', a.toRow());
      db.enqueue('accounts', a.id, 'upsert', payload: jsonEncode(a.toRow()));
    });
  }

  void deleteAccount(Account a) {
    a.deleted = true;
    a.updatedAt = nowIso();
    a.version += 1;
    db.transaction(() {
      db.upsert('accounts', a.toRow());
      db.enqueue('accounts', a.id, 'delete',
          payload: jsonEncode({'id': a.id}));
    });
  }

  List<Transaction> transactions({
    String? type,
    String? category,
    String? from,
    String? to,
    String? accountId,
    String? search,
    bool includeDeleted = false,
  }) {
    final where = <String>[];
    final params = <Object?>[];
    if (!includeDeleted) where.add('deleted = 0');
    if (type != null) {
      where.add('type = ?');
      params.add(type);
    }
    if (category != null) {
      where.add('category = ?');
      params.add(category);
    }
    if (accountId != null) {
      where.add('account_id = ?');
      params.add(accountId);
    }
    if (from != null) {
      where.add('occurred_at >= ?');
      params.add(from);
    }
    if (to != null) {
      where.add('occurred_at <= ?');
      params.add(to);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(description LIKE ? OR category LIKE ?)');
      final q = '%${search.trim()}%';
      params.addAll([q, q]);
    }
    final sql = 'SELECT * FROM transactions '
        '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY occurred_at DESC, created_at DESC';
    return db.select(sql, params).map(Transaction.fromRow).toList();
  }

  Transaction? transactionById(String id) {
    final rows =
        db.select('SELECT * FROM transactions WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    return Transaction.fromRow(rows.first);
  }

  void saveTransaction(Transaction t) {
    t.updatedAt = nowIso();
    t.version += 1;
    db.transaction(() {
      db.upsert('transactions', t.toRow());
      db.enqueue('transactions', t.id, 'upsert',
          payload: jsonEncode(t.toRow()));
    });
  }

  void deleteTransaction(Transaction t) {
    t.deleted = true;
    t.updatedAt = nowIso();
    t.version += 1;
    db.transaction(() {
      db.upsert('transactions', t.toRow());
      db.enqueue('transactions', t.id, 'delete',
          payload: jsonEncode({'id': t.id}));
    });
  }

  /// Sums income/expense for a `yyyy-MM` month (or an arbitrary range).
  ({double income, double expense}) totals({String? from, String? to}) {
    final where = <String>['deleted = 0'];
    final params = <Object?>[];
    if (from != null) {
      where.add('occurred_at >= ?');
      params.add(from);
    }
    if (to != null) {
      where.add('occurred_at <= ?');
      params.add(to);
    }
    final rows = db.select(
      "SELECT COALESCE(SUM(CASE WHEN type='income' THEN amount END),0) AS inc, "
      "COALESCE(SUM(CASE WHEN type='expense' THEN amount END),0) AS exp "
      'FROM transactions WHERE ${where.join(' AND ')}',
      params,
    );
    return (
      income: (rows.first['inc'] as num?)?.toDouble() ?? 0,
      expense: (rows.first['exp'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Per-category expense breakdown for charts.
  List<({String category, double amount})> expenseByCategory(
      {String? from, String? to}) {
    final where = <String>["deleted = 0", "type = 'expense'"];
    final params = <Object?>[];
    if (from != null) {
      where.add('occurred_at >= ?');
      params.add(from);
    }
    if (to != null) {
      where.add('occurred_at <= ?');
      params.add(to);
    }
    return db
        .select(
          'SELECT category, SUM(amount) AS amt FROM transactions '
          'WHERE ${where.join(' AND ')} '
          'GROUP BY category ORDER BY amt DESC',
          params,
        )
        .map((r) => (
              category: r['category'] as String? ?? 'general',
              amount: (r['amt'] as num?)?.toDouble() ?? 0,
            ))
        .toList();
  }

  /// Daily balance series for a chart within [from, to].
  List<({String date, double amount})> expenseByDay(
      {required String from, required String to}) {
    return db
        .select(
          "SELECT occurred_at AS d, SUM(amount) AS amt FROM transactions "
          "WHERE deleted = 0 AND type = 'expense' AND occurred_at >= ? "
          'AND occurred_at <= ? GROUP BY occurred_at ORDER BY occurred_at ASC',
          [from, to],
        )
        .map((r) => (
              date: r['d'] as String? ?? '',
              amount: (r['amt'] as num?)?.toDouble() ?? 0,
            ))
        .toList();
  }

  // ------------------------------------------------------------- Contacts

  List<Contact> contacts({String? category, String? search, bool includeDeleted = false}) {
    final where = <String>[];
    final params = <Object?>[];
    if (!includeDeleted) where.add('deleted = 0');
    if (category != null) {
      where.add('category = ?');
      params.add(category);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(name LIKE ? OR phone LIKE ? OR email LIKE ?)');
      final q = '%${search.trim()}%';
      params.addAll([q, q, q]);
    }
    final sql = 'SELECT * FROM contacts '
        '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY name ASC';
    return db.select(sql, params).map(Contact.fromRow).toList();
  }

  Contact? contact(String id) {
    final rows =
        db.select('SELECT * FROM contacts WHERE id = ?', [id]);
    if (rows.isEmpty) return null;
    return Contact.fromRow(rows.first);
  }

  void saveContact(Contact c) {
    c.updatedAt = nowIso();
    c.version += 1;
    db.transaction(() {
      db.upsert('contacts', c.toRow());
      db.enqueue('contacts', c.id, 'upsert', payload: jsonEncode(c.toRow()));
    });
  }

  void deleteContact(Contact c) {
    c.deleted = true;
    c.updatedAt = nowIso();
    c.version += 1;
    db.transaction(() {
      db.upsert('contacts', c.toRow());
      db.enqueue('contacts', c.id, 'delete',
          payload: jsonEncode({'id': c.id}));
    });
  }

  // ------------------------------------------------------- Notifications

  List<AppNotification> notifications({bool unreadOnly = false}) {
    final sql = 'SELECT * FROM notifications WHERE deleted = 0 '
        '${unreadOnly ? 'AND read_at IS NULL ' : ''}'
        'ORDER BY created_at DESC LIMIT 200';
    return db.select(sql).map(AppNotification.fromRow).toList();
  }

  int unreadCount() {
    final rows = db.select(
        'SELECT COUNT(*) AS c FROM notifications '
        'WHERE deleted = 0 AND read_at IS NULL');
    return (rows.first['c'] as int?) ?? 0;
  }

  void addNotification(AppNotification n) {
    n.updatedAt = nowIso();
    db.transaction(() {
      db.upsert('notifications', n.toRow());
      db.enqueue('notifications', n.id, 'upsert',
          payload: jsonEncode(n.toRow()));
    });
  }

  void markNotificationRead(String id) {
    final n = notifications().where((x) => x.id == id).firstOrNull;
    if (n == null) return;
    n.readAt = nowIso();
    n.updatedAt = nowIso();
    n.version += 1;
    db.transaction(() {
      db.upsert('notifications', n.toRow());
      db.enqueue('notifications', id, 'upsert',
          payload: jsonEncode(n.toRow()));
    });
  }

  void markAllNotificationsRead() {
    final ids = db
        .select(
            'SELECT id FROM notifications WHERE deleted = 0 AND read_at IS NULL')
        .map((r) => r['id'] as String)
        .toList();
    for (final id in ids) {
      markNotificationRead(id);
    }
  }

  // ----------------------------------------------------------- Budget

  /// Monthly spending budget, stored as a plain setting.
  ///
  /// `0` means "not defined" — there is no implicit budget and no fake one.
  double monthlyBudget() =>
      double.tryParse(db.getSetting('monthly_budget') ?? '') ?? 0;

  void setMonthlyBudget(double value) {
    db.setSetting('monthly_budget',
        value <= 0 ? '' : value.toStringAsFixed(0));
  }

  // ---------------------------------------------------------------- Goals

  List<Goal> goals({String? status, String? horizon}) {
    var sql = 'SELECT * FROM goals WHERE deleted = 0';
    final args = <Object?>[];
    if (status != null) {
      sql += ' AND status = ?';
      args.add(status);
    }
    if (horizon != null) {
      sql += ' AND horizon = ?';
      args.add(horizon);
    }
    sql += " ORDER BY CASE status WHEN 'active' THEN 0 ELSE 1 END, "
        'due_at IS NULL, due_at, created_at DESC';
    return db.select(sql, args).map(Goal.fromRow).toList();
  }

  void saveGoal(Goal g) {
    g.updatedAt = nowIso();
    g.version += 1;
    db.transaction(() {
      db.upsert('goals', g.toRow());
      db.enqueue('goals', g.id, 'upsert', payload: jsonEncode(g.toRow()));
    });
  }

  void deleteGoal(Goal g) {
    g.deleted = true;
    g.updatedAt = nowIso();
    g.version += 1;
    db.transaction(() {
      db.upsert('goals', g.toRow());
      db.enqueue('goals', g.id, 'delete', payload: jsonEncode({'id': g.id}));
    });
  }

  /// Goals grouped by horizon, for the Goals board.
  Map<String, List<Goal>> goalsByHorizon() {
    final out = <String, List<Goal>>{};
    for (final g in goals()) {
      out.putIfAbsent(g.horizon, () => []).add(g);
    }
    return out;
  }

  // ---------------------------------------------------------------- Habits

  List<Habit> habits() => db
      .select('SELECT * FROM habits WHERE deleted = 0 ORDER BY name')
      .map(Habit.fromRow)
      .toList();

  void saveHabit(Habit h) {
    h.updatedAt = nowIso();
    h.version += 1;
    db.transaction(() {
      db.upsert('habits', h.toRow());
      db.enqueue('habits', h.id, 'upsert', payload: jsonEncode(h.toRow()));
    });
  }

  void deleteHabit(Habit h) {
    h.deleted = true;
    h.updatedAt = nowIso();
    h.version += 1;
    db.transaction(() {
      db.upsert('habits', h.toRow());
      db.enqueue('habits', h.id, 'delete', payload: jsonEncode({'id': h.id}));
    });
  }

  /// All check-in days for one habit, oldest first (`yyyy-MM-dd`).
  List<String> habitDays(String habitId) => db
      .select('SELECT day FROM habit_logs WHERE habit_id = ? ORDER BY day',
          [habitId])
      .map((r) => r['day'] as String)
      .toList();

  /// `habitId -> set of days`, loaded in one pass for the whole board.
  Map<String, Set<String>> habitDaysAll() {
    final out = <String, Set<String>>{};
    for (final r in db.select('SELECT habit_id, day FROM habit_logs')) {
      (out[r['habit_id'] as String] ??= <String>{}).add(r['day'] as String);
    }
    return out;
  }

  /// True when [habit] is checked in on [day] (`yyyy-MM-dd`).
  bool habitDoneOn(String habitId, String day) {
    final rows = db.select(
        'SELECT 1 FROM habit_logs WHERE habit_id = ? AND day = ? LIMIT 1',
        [habitId, day]);
    return rows.isNotEmpty;
  }

  /// Toggle a check-in and keep the streak counters in step.
  ///
  /// Returns the new "done today" state. Streak rules: a streak survives a
  /// one-day gap and breaks the moment a full day is missed, which is the
  /// behaviour people expect from a habit tracker.
  bool toggleHabitToday(Habit h, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = _dayKey(ref);
    final yest = _dayKey(ref.subtract(const Duration(days: 1)));
    final yesterday = h.lastDoneAt != null &&
        h.lastDoneAt!.substring(0, 10) == yest;

    return db.transaction(() {
      final had = habitDoneOn(h.id, today);
      if (had) {
        db.execute('DELETE FROM habit_logs WHERE habit_id = ? AND day = ?',
            [h.id, today]);
        // Rolling back today's tick must not erase a streak built before it.
        return false;
      }

      db.execute(
        'INSERT INTO habit_logs(id, habit_id, day, created_at) '
        'VALUES(?, ?, ?, ?)',
        [newId(), h.id, today, nowIso()],
      );

      if (h.lastDoneAt?.substring(0, 10) == today) {
        // already counted today — keep the counter as it is
      } else if (yesterday || h.lastDoneAt == null || h.streak == 0) {
        h.streak = yesterday ? h.streak + 1 : 1;
      } else {
        // A gap of more than one day: the run is over, restart at one.
        h.streak = 1;
      }
      if (h.streak > h.bestStreak) h.bestStreak = h.streak;
      h.lastDoneAt = nowIso();
      h.updatedAt = nowIso();
      h.version += 1;
      db.upsert('habits', h.toRow());
      db.enqueue('habits', h.id, 'upsert', payload: jsonEncode(h.toRow()));
      return true;
    });
  }

  /// Longest run of consecutive checked-in days ending at [from].
  int habitLongestRun(String habitId, {DateTime? from}) {
    final days = habitDays(habitId).toSet();
    if (days.isEmpty) return 0;
    var cursor = from ?? DateTime.now();
    // Walk backwards from today; stop at the first gap.
    if (!days.contains(_dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(_dayKey(cursor))) return 0;
    }
    var best = 0;
    while (days.contains(_dayKey(cursor))) {
      best++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return best;
  }

  // ------------------------------------------------------------ Health logs

  List<HealthLog> healthLogs({String? metric, DateTime? from, DateTime? to}) {
    var sql = 'SELECT * FROM health_logs WHERE deleted = 0';
    final args = <Object?>[];
    if (metric != null) {
      sql += ' AND metric = ?';
      args.add(metric);
    }
    if (from != null) {
      sql += ' AND day >= ?';
      args.add(_dayKey(from));
    }
    if (to != null) {
      sql += ' AND day <= ?';
      args.add(_dayKey(to));
    }
    sql += ' ORDER BY day DESC, created_at DESC LIMIT 500';
    return db.select(sql, args).map(HealthLog.fromRow).toList();
  }

  void saveHealthLog(HealthLog h) {
    h.updatedAt = nowIso();
    h.version += 1;
    db.transaction(() {
      db.upsert('health_logs', h.toRow());
      db.enqueue('health_logs', h.id, 'upsert',
          payload: jsonEncode(h.toRow()));
    });
  }

  void deleteHealthLog(HealthLog h) {
    h.deleted = true;
    h.updatedAt = nowIso();
    h.version += 1;
    db.transaction(() {
      db.upsert('health_logs', h.toRow());
      db.enqueue('health_logs', h.id, 'delete',
          payload: jsonEncode({'id': h.id}));
    });
  }

  /// Average of [metric] over the window, or null when nothing is recorded.
  double? healthAverage(String metric, {DateTime? from, DateTime? to}) {
    final rows = healthLogs(metric: metric, from: from, to: to);
    if (rows.isEmpty) return null;
    final sum = rows.fold<double>(0, (s, r) => s + r.value);
    return sum / rows.length;
  }

  /// `yyyy-MM-dd` key used by every day-scoped table.
  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  // ------------------------------------------------------------ Dashboard

  Map<String, int> dashboardStats(String date) {
    final tasksToday = db.select(
      'SELECT COUNT(*) AS c FROM tasks WHERE deleted = 0 AND due_date = ?',
      [date],
    );
    final openTasks = db.select(
        "SELECT COUNT(*) AS c FROM tasks WHERE deleted = 0 AND status != 'done'");
    final projectsActive = db.select(
        "SELECT COUNT(*) AS c FROM projects WHERE deleted = 0 AND status = 'active'");
    final monthPrefix = date.substring(0, 7);
    final txMonth = db.select(
      "SELECT COALESCE(SUM(CASE WHEN type='income' THEN amount END),0) AS inc, "
      "COALESCE(SUM(CASE WHEN type='expense' THEN amount END),0) AS exp "
      'FROM transactions WHERE deleted = 0 AND occurred_at LIKE ?',
      ['$monthPrefix%'],
    );
    return {
      'tasksToday': (tasksToday.first['c'] as int?) ?? 0,
      'openTasks': (openTasks.first['c'] as int?) ?? 0,
      'projectsActive': (projectsActive.first['c'] as int?) ?? 0,
      'monthIncome': ((txMonth.first['inc'] as num?) ?? 0).round(),
      'monthExpense': ((txMonth.first['exp'] as num?) ?? 0).round(),
    };
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
