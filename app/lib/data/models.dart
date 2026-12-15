/// Domain models for AMIR OS.
///
/// Every entity carries the sync metadata required by the offline-first
/// architecture: `id`, `createdAt`, `updatedAt`, `version`, `deleted`.
library;

String newId() {
  // RFC4122-ish v4 id without external dependency.
  final rand = _rand;
  final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

final _rand = _Rng();

class _Rng {
  int _s = DateTime.now().microsecondsSinceEpoch & 0x7fffffff;

  int nextInt(int max) {
    // xorshift32 — deterministic enough for id generation.
    _s ^= (_s << 13) & 0x7fffffff;
    _s ^= _s >> 17;
    _s ^= (_s << 5) & 0x7fffffff;
    return _s % max;
  }
}

String nowIso() => DateTime.now().toUtc().toIso8601String();

/// Parses an ISO timestamp defensively; returns [fallback] on garbage.
DateTime parseIso(String? iso, {DateTime? fallback}) {
  if (iso == null || iso.isEmpty) return fallback ?? DateTime.now();
  try {
    return DateTime.parse(iso).toLocal();
  } catch (_) {
    return fallback ?? DateTime.now();
  }
}

// ---------------------------------------------------------------- Task

class Task {
  Task({
    required this.id,
    required this.title,
    this.notes = '',
    this.projectId,
    this.category = 'personal',
    this.priority = 1, // 0 low, 1 normal, 2 high, 3 urgent
    this.status = 'todo', // todo | doing | done
    this.startDate,
    this.dueDate,
    this.scheduledTime,
    this.recurring,
    this.parentId,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String title;
  String notes;
  String? projectId;
  String category;
  int priority;
  String status;
  String? startDate; // yyyy-MM-dd
  String? dueDate; // yyyy-MM-dd
  String? scheduledTime; // HH:mm
  String? recurring; // daily | weekly | monthly | null
  String? parentId;
  String? completedAt;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  bool get isDone => status == 'done';

  bool get isOverdue {
    if (isDone || deleted || dueDate == null) return false;
    final due = DateTime.tryParse(dueDate!);
    if (due == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return due.isBefore(today);
  }

  Map<String, Object?> toRow() => {
        'id': id,
        'title': title,
        'notes': notes,
        'project_id': projectId,
        'category': category,
        'priority': priority,
        'status': status,
        'start_date': startDate,
        'due_date': dueDate,
        'scheduled_time': scheduledTime,
        'recurring': recurring,
        'parent_id': parentId,
        'completed_at': completedAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory Task.fromRow(Map<String, Object?> r) => Task(
        id: r['id'] as String,
        title: r['title'] as String? ?? '',
        notes: r['notes'] as String? ?? '',
        projectId: r['project_id'] as String?,
        category: r['category'] as String? ?? 'personal',
        priority: (r['priority'] as int?) ?? 1,
        status: r['status'] as String? ?? 'todo',
        startDate: r['start_date'] as String?,
        dueDate: r['due_date'] as String?,
        scheduledTime: r['scheduled_time'] as String?,
        recurring: r['recurring'] as String?,
        parentId: r['parent_id'] as String?,
        completedAt: r['completed_at'] as String?,
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ---------------------------------------------------------------- Project

class Project {
  Project({
    required this.id,
    required this.name,
    this.description = '',
    this.objective = '',
    this.budget = 0,
    this.currency = 'IRR',
    this.status = 'active', // active | paused | done
    this.progress = 0,
    this.startDate,
    this.dueDate,
    this.color = '#D32F2F',
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String name;
  String description;
  String objective;
  double budget;
  String currency;
  String status;
  int progress; // 0..100
  String? startDate;
  String? dueDate;
  String color;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  Map<String, Object?> toRow() => {
        'id': id,
        'name': name,
        'description': description,
        'objective': objective,
        'budget': budget,
        'currency': currency,
        'status': status,
        'progress': progress,
        'start_date': startDate,
        'due_date': dueDate,
        'color': color,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory Project.fromRow(Map<String, Object?> r) => Project(
        id: r['id'] as String,
        name: r['name'] as String? ?? '',
        description: r['description'] as String? ?? '',
        objective: r['objective'] as String? ?? '',
        budget: (r['budget'] as num?)?.toDouble() ?? 0,
        currency: r['currency'] as String? ?? 'IRR',
        status: r['status'] as String? ?? 'active',
        progress: (r['progress'] as int?) ?? 0,
        startDate: r['start_date'] as String?,
        dueDate: r['due_date'] as String?,
        color: r['color'] as String? ?? '#D32F2F',
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ---------------------------------------------------------------- Note

class Note {
  Note({
    required this.id,
    required this.title,
    this.body = '',
    this.folder = 'general',
    this.tags = '',
    this.pinned = false,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String title;
  String body;
  String folder;
  String tags; // comma separated
  bool pinned;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  Map<String, Object?> toRow() => {
        'id': id,
        'title': title,
        'body': body,
        'folder': folder,
        'tags': tags,
        'pinned': pinned ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory Note.fromRow(Map<String, Object?> r) => Note(
        id: r['id'] as String,
        title: r['title'] as String? ?? '',
        body: r['body'] as String? ?? '',
        folder: r['folder'] as String? ?? 'general',
        tags: r['tags'] as String? ?? '',
        pinned: ((r['pinned'] as int?) ?? 0) == 1,
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ---------------------------------------------------------------- Event

class CalEvent {
  CalEvent({
    required this.id,
    required this.title,
    required this.startAt,
    this.endAt,
    this.allDay = false,
    this.location = '',
    this.category = 'personal',
    this.reminderAt,
    this.notes = '',
    this.projectId,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String title;
  String startAt; // ISO
  String? endAt; // ISO
  bool allDay;
  String location;
  String category;
  String? reminderAt; // ISO
  String notes;
  String? projectId;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  DateTime get start => parseIso(startAt);
  DateTime? get end => endAt == null ? null : parseIso(endAt);

  bool overlaps(CalEvent other) {
    final s1 = start;
    final e1 = end ?? s1.add(const Duration(hours: 1));
    final s2 = other.start;
    final e2 = other.end ?? s2.add(const Duration(hours: 1));
    return s1.isBefore(e2) && s2.isBefore(e1);
  }

  Map<String, Object?> toRow() => {
        'id': id,
        'title': title,
        'start_at': startAt,
        'end_at': endAt,
        'all_day': allDay ? 1 : 0,
        'location': location,
        'category': category,
        'reminder_at': reminderAt,
        'notes': notes,
        'project_id': projectId,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory CalEvent.fromRow(Map<String, Object?> r) => CalEvent(
        id: r['id'] as String,
        title: r['title'] as String? ?? '',
        startAt: r['start_at'] as String? ?? nowIso(),
        endAt: r['end_at'] as String?,
        allDay: ((r['all_day'] as int?) ?? 0) == 1,
        location: r['location'] as String? ?? '',
        category: r['category'] as String? ?? 'personal',
        reminderAt: r['reminder_at'] as String?,
        notes: r['notes'] as String? ?? '',
        projectId: r['project_id'] as String?,
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ---------------------------------------------------------------- Finance

class Account {
  Account({
    required this.id,
    required this.name,
    this.kind = 'cash', // cash | bank | wallet
    this.openingBalance = 0,
    this.currency = 'IRR',
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String name;
  String kind;
  double openingBalance;
  String currency;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  Map<String, Object?> toRow() => {
        'id': id,
        'name': name,
        'kind': kind,
        'opening_balance': openingBalance,
        'currency': currency,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory Account.fromRow(Map<String, Object?> r) => Account(
        id: r['id'] as String,
        name: r['name'] as String? ?? '',
        kind: r['kind'] as String? ?? 'cash',
        openingBalance: (r['opening_balance'] as num?)?.toDouble() ?? 0,
        currency: r['currency'] as String? ?? 'IRR',
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

class Transaction {
  Transaction({
    required this.id,
    required this.type, // income | expense
    required this.amount,
    this.category = 'general',
    this.accountId,
    this.projectId,
    this.description = '',
    required this.occurredAt, // yyyy-MM-dd
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String type;
  double amount;
  String category;
  String? accountId;
  String? projectId;
  String description;
  String occurredAt;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  bool get isIncome => type == 'income';

  Map<String, Object?> toRow() => {
        'id': id,
        'type': type,
        'amount': amount,
        'category': category,
        'account_id': accountId,
        'project_id': projectId,
        'description': description,
        'occurred_at': occurredAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory Transaction.fromRow(Map<String, Object?> r) => Transaction(
        id: r['id'] as String,
        type: r['type'] as String? ?? 'expense',
        amount: (r['amount'] as num?)?.toDouble() ?? 0,
        category: r['category'] as String? ?? 'general',
        accountId: r['account_id'] as String?,
        projectId: r['project_id'] as String?,
        description: r['description'] as String? ?? '',
        occurredAt: r['occurred_at'] as String? ?? '',
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ---------------------------------------------------------------- Contact

class Contact {
  Contact({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.category = 'personal', // personal | business | artist | customer
    this.notes = '',
    this.lastContactAt,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String name;
  String phone;
  String email;
  String category;
  String notes;
  String? lastContactAt;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  Map<String, Object?> toRow() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'category': category,
        'notes': notes,
        'last_contact_at': lastContactAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory Contact.fromRow(Map<String, Object?> r) => Contact(
        id: r['id'] as String,
        name: r['name'] as String? ?? '',
        phone: r['phone'] as String? ?? '',
        email: r['email'] as String? ?? '',
        category: r['category'] as String? ?? 'personal',
        notes: r['notes'] as String? ?? '',
        lastContactAt: r['last_contact_at'] as String?,
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ---------------------------------------------------------------- App notification

class AppNotification {
  AppNotification({
    required this.id,
    required this.kind, // reminder | system | report
    required this.title,
    this.body = '',
    this.refType,
    this.refId,
    this.scheduledAt,
    this.readAt,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String kind;
  String title;
  String body;
  String? refType;
  String? refId;
  String? scheduledAt;
  String? readAt;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  bool get isRead => readAt != null;

  Map<String, Object?> toRow() => {
        'id': id,
        'kind': kind,
        'title': title,
        'body': body,
        'ref_type': refType,
        'ref_id': refId,
        'scheduled_at': scheduledAt,
        'read_at': readAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory AppNotification.fromRow(Map<String, Object?> r) => AppNotification(
        id: r['id'] as String,
        kind: r['kind'] as String? ?? 'system',
        title: r['title'] as String? ?? '',
        body: r['body'] as String? ?? '',
        refType: r['ref_type'] as String?,
        refId: r['ref_id'] as String?,
        scheduledAt: r['scheduled_at'] as String?,
        readAt: r['read_at'] as String?,
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? r['created_at'] as String? ?? nowIso(),
        version: (r['version'] as num?)?.toInt() ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ---------------------------------------------------------------- Goal

/// A goal with a horizon, a category and a progress percentage.
///
/// Mirrors the backend `Goals` sheet exactly so it syncs without a mapping
/// layer.
class Goal {
  Goal({
    required this.id,
    required this.title,
    this.horizon = 'mid', // short | mid | long
    this.category = 'personal',
    this.status = 'active', // active | paused | done | dropped
    this.progress = 0,
    this.dueAt,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String title;
  String horizon;
  String category;
  String status;
  int progress;
  String? dueAt;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  /// 0…1, clamped — safe to hand straight to a progress bar.
  double get progressFraction =>
      (progress.clamp(0, 100)) / 100.0;

  bool get isDone => status == 'done';

  Map<String, Object?> toRow() => {
        'id': id,
        'title': title,
        'horizon': horizon,
        'category': category,
        'status': status,
        'progress': progress,
        'due_at': dueAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory Goal.fromRow(Map<String, Object?> r) => Goal(
        id: r['id'] as String,
        title: r['title'] as String? ?? '',
        horizon: r['horizon'] as String? ?? 'mid',
        category: r['category'] as String? ?? 'personal',
        status: r['status'] as String? ?? 'active',
        progress: ((r['progress'] as num?) ?? 0).toInt(),
        dueAt: r['due_at'] as String?,
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ---------------------------------------------------------------- Habit

/// A repeating habit with a streak.
///
/// Streak state lives on the row itself (as the backend schema expects) so it
/// syncs; the per-day check-in history lives in the device-local [HabitLog].
class Habit {
  Habit({
    required this.id,
    required this.name,
    this.frequency = 'daily', // daily | weekly | monthly
    this.target = 1,
    this.streak = 0,
    this.bestStreak = 0,
    this.lastDoneAt,
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String name;
  String frequency;
  int target;
  int streak;
  int bestStreak;
  String? lastDoneAt;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  Map<String, Object?> toRow() => {
        'id': id,
        'name': name,
        'frequency': frequency,
        'target': target,
        'streak': streak,
        'best_streak': bestStreak,
        'last_done_at': lastDoneAt,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory Habit.fromRow(Map<String, Object?> r) => Habit(
        id: r['id'] as String,
        name: r['name'] as String? ?? '',
        frequency: r['frequency'] as String? ?? 'daily',
        target: ((r['target'] as num?) ?? 1).toInt(),
        streak: ((r['streak'] as num?) ?? 0).toInt(),
        bestStreak: ((r['best_streak'] as num?) ?? 0).toInt(),
        lastDoneAt: r['last_done_at'] as String?,
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}

// ------------------------------------------------------------- Habit log

/// One check-in day for a habit.
///
/// Deliberately device-local: it is not in the backend schema, so it is never
/// pushed. Streak counters still sync because they live on [Habit].
class HabitLog {
  HabitLog({
    required this.id,
    required this.habitId,
    required this.day,
    required this.createdAt,
  });

  String id;
  String habitId;

  /// `yyyy-MM-dd`
  String day;
  String createdAt;

  Map<String, Object?> toRow() => {
        'id': id,
        'habit_id': habitId,
        'day': day,
        'created_at': createdAt,
      };

  factory HabitLog.fromRow(Map<String, Object?> r) => HabitLog(
        id: r['id'] as String,
        habitId: r['habit_id'] as String? ?? '',
        day: r['day'] as String? ?? '',
        createdAt: r['created_at'] as String? ?? nowIso(),
      );
}

// ------------------------------------------------------------ Health log

/// A single health measurement for a day.
///
/// Metrics are free-form (`sleep`, `weight`, `stress`, `energy`, `steps`,
/// `exercise`, `water`, `meditation`) so new ones need no migration. AMIR OS
/// records what you tell it and reports trends — it never claims to diagnose.
class HealthLog {
  HealthLog({
    required this.id,
    required this.day,
    required this.metric,
    required this.value,
    this.note = '',
    required this.createdAt,
    required this.updatedAt,
    this.version = 1,
    this.deleted = false,
  });

  String id;
  String day;
  String metric;
  double value;
  String note;
  String createdAt;
  String updatedAt;
  int version;
  bool deleted;

  Map<String, Object?> toRow() => {
        'id': id,
        'day': day,
        'metric': metric,
        'value': value,
        'note': note,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'version': version,
        'deleted': deleted ? 1 : 0,
      };

  factory HealthLog.fromRow(Map<String, Object?> r) => HealthLog(
        id: r['id'] as String,
        day: r['day'] as String? ?? '',
        metric: r['metric'] as String? ?? '',
        value: ((r['value'] as num?) ?? 0).toDouble(),
        note: r['note'] as String? ?? '',
        createdAt: r['created_at'] as String? ?? nowIso(),
        updatedAt: r['updated_at'] as String? ?? nowIso(),
        version: (r['version'] as int?) ?? 1,
        deleted: ((r['deleted'] as int?) ?? 0) == 1,
      );
}
