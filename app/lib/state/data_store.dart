import 'dart:convert';

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api_client.dart';
import '../data/database.dart';
import '../data/models.dart';
import '../data/repositories.dart';
import '../data/sync_engine.dart';
import '../core/auth_service.dart';
import '../core/theme_style.dart';
import '../core/launcher_prefs.dart';
import '../core/installed_apps.dart';

/// Holds every entity collection the UI renders and keeps them fresh after
/// each mutation. All reads come from SQLite — never from the network — so
/// the interface stays fully usable offline.
class DataStore extends ChangeNotifier {
  DataStore(this.repos, this.sync, this.auth);

  final Repositories repos;
  final SyncEngine sync;
  final AuthService auth;

  List<Task> tasks = [];
  List<Project> projects = [];
  List<Note> notes = [];
  List<CalEvent> events = [];
  List<Account> accounts = [];
  List<Transaction> transactions = [];
  List<Contact> contacts = [];
  List<AppNotification> notifications = [];
  List<Goal> goals = [];
  List<Habit> habits = [];
  List<HealthLog> healthLogs = [];

  /// `habitId -> set of yyyy-MM-dd` check-ins, loaded once per reload.
  Map<String, Set<String>> habitCheckins = {};

  Map<String, int> stats = {};
  int unreadNotifications = 0;

  String _taskFilterStatus = 'all';
  String _taskSearch = '';
  String? _taskProjectId;
  DateTime _visibleMonth = DateTime.now();
  DateTimeRangeLike? _financeRange;
  AmosThemeStyle _themeStyle = AmosThemeStyle.glassmorphism;
  LauncherPrefs _launcherPrefs = const LauncherPrefs();
  List<InstalledApp> installedApps = [];
  bool appsSupported = false;

  /// `packageName -> how many times it has been launched from AMIR OS`.
  /// Drives the "most used" strip; never leaves the device.
  final Map<String, int> launchCounts = {};

  String get taskFilterStatus => _taskFilterStatus;
  String get taskSearch => _taskSearch;
  String? get taskProjectId => _taskProjectId;
  DateTime get visibleMonth => _visibleMonth;
  DateTimeRangeLike? get financeRange => _financeRange;

  /// The active visual style. Read by `AmosStyleScope` on every rebuild, so
  /// changing it repaints the whole app.
  AmosThemeStyle get themeStyle => _themeStyle;

  /// Launcher layout preferences (icon shape, grid, toggles).
  LauncherPrefs get launcherPrefs => _launcherPrefs;

  /// Apps ordered by launch count, most frequent first. Ties break on the
  /// most recently launched, which needs [lastLaunched] to be populated.
  List<InstalledApp> get suggestedApps {
    if (installedApps.isEmpty) return const [];
    final sorted = [...installedApps]
      ..sort((a, b) {
        final ca = launchCounts[a.packageName] ?? 0;
        final cb = launchCounts[b.packageName] ?? 0;
        if (ca != cb) return cb - ca;
        return (lastLaunched[b.packageName] ?? 0) -
            (lastLaunched[a.packageName] ?? 0);
      });
    return sorted.take(8).toList();
  }

  /// `packageName -> epoch millis` of the last launch.
  final Map<String, int> lastLaunched = {};

  bool _disposed = false;

  // ------------------------------------------------------------- filters

  void setTaskFilter(String status) {
    _taskFilterStatus = status;
    reloadTasks();
    notifyListeners();
  }

  void setTaskProject(String? projectId) {
    _taskProjectId = projectId;
    reloadTasks();
    notifyListeners();
  }

  void setTaskSearch(String value) {
    _taskSearch = value;
    reloadTasks();
    notifyListeners();
  }

  void setVisibleMonth(DateTime month) {
    _visibleMonth = DateTime(month.year, month.month, 1);
    reloadEvents();
    notifyListeners();
  }

  void setFinanceRange(DateTimeRangeLike? range) {
    _financeRange = range;
    reloadFinance();
    notifyListeners();
  }

  // -------------------------------------------------------------- reloads

  void reloadTasks() {
    final status = _taskFilterStatus == 'all' ? null : _taskFilterStatus;
    tasks = repos.tasks(
      status: status,
      projectId: _taskProjectId,
      search: _taskSearch.isEmpty ? null : _taskSearch,
    );
    _notify();
  }

  void reloadProjects() {
    projects = repos.projects();
    _notify();
  }

  void reloadNotes() {
    notes = repos.notes();
    _notify();
  }

  void reloadEvents() {
    final monthStart = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final nextMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1);
    events = repos.events(from: monthStart.subtract(const Duration(days: 7)),
        to: nextMonth.add(const Duration(days: 7)));
    _notify();
  }

  void reloadFinance() {
    accounts = repos.accounts();
    final r = _financeRange;
    transactions = repos.transactions(
      from: r?.from,
      to: r?.to,
    );
    _notify();
  }

  void reloadContacts() {
    contacts = repos.contacts();
    _notify();
  }

  void reloadNotifications() {
    notifications = repos.notifications();
    unreadNotifications = repos.unreadCount();
    _notify();
  }

  void reloadGoals() {
    goals = repos.goals();
    _notify();
  }

  void reloadHabits() {
    habits = repos.habits();
    habitCheckins = repos.habitDaysAll();
    _notify();
  }

  void reloadHealth() {
    healthLogs = repos.healthLogs();
    _notify();
  }

  void reloadStats() {
    final now = DateTime.now();
    final date =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    stats = repos.dashboardStats(date);
    _notify();
  }

  /// Reloads everything the dashboard and lists depend on.
  /// Reads style and launcher preferences once at graph construction.
  void loadPreferences() {
    _themeStyle = AmosThemeStyle.fromId(repos.db.getSetting('theme_style'));
    // Mirror before the first frame so pure helpers see the right value.
    AmosStyleScope.current = _themeStyle;

    try {
      final raw = repos.db.getSetting('launcher_prefs');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, Object?>) {
          _launcherPrefs = LauncherPrefs.fromJson(decoded);
        }
      }
    } catch (_) {
      _launcherPrefs = const LauncherPrefs();
    }

    try {
      final raw = repos.db.getSetting('launch_counts');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, Object?>) {
          launchCounts
            ..clear()
            ..addAll(decoded.map((k, v) => MapEntry(
                k, v is num ? v.toInt() : int.tryParse('$v') ?? 0)));
        }
      }
      final rawLast = repos.db.getSetting('launch_last');
      if (rawLast != null && rawLast.isNotEmpty) {
        final decoded = jsonDecode(rawLast);
        if (decoded is Map<String, Object?>) {
          lastLaunched
            ..clear()
            ..addAll(decoded.map((k, v) => MapEntry(
                k, v is num ? v.toInt() : int.tryParse('$v') ?? 0)));
        }
      }
    } catch (_) {
      // A corrupt counter is not worth failing startup over.
    }
  }

  void setLauncherPrefs(LauncherPrefs prefs) {
    _launcherPrefs = prefs;
    repos.db.setSetting('launcher_prefs', jsonEncode(pkgToJson(prefs)));
    notifyListeners();
  }

  /// Records a launch so the "most used" strip learns from real use.
  void recordLaunch(String packageName) {
    if (packageName.isEmpty) return;
    launchCounts[packageName] = (launchCounts[packageName] ?? 0) + 1;
    lastLaunched[packageName] = DateTime.now().millisecondsSinceEpoch;
    repos.db.setSetting(
        'launch_counts', jsonEncode(Map<String, Object?>.from(launchCounts)));
    repos.db.setSetting(
        'launch_last', jsonEncode(Map<String, Object?>.from(lastLaunched)));
    notifyListeners();
  }

  /// Loads the installed-app list once; the drawer and the home screen both
  /// read it so the icons are not decoded twice.
  Future<void> loadInstalledApps() async {
    if (!await AppDrawerController.isSupported) {
      appsSupported = false;
      installedApps = const [];
      notifyListeners();
      return;
    }
    appsSupported = true;
    installedApps = await AppDrawerController.loadApps();
    notifyListeners();
  }

  static Map<String, Object?> pkgToJson(LauncherPrefs p) => p.toJson();

  /// Switches the visual style and persists it.
  void setThemeStyle(AmosThemeStyle style) {
    if (style == _themeStyle) return;
    _themeStyle = style;
    repos.db.setSetting('theme_style', style.name);
    AmosStyleScope.current = style;
    notifyListeners();
  }

  void reloadAll() {
    reloadTasks();
    reloadProjects();
    reloadNotes();
    reloadEvents();
    reloadFinance();
    reloadContacts();
    reloadNotifications();
    reloadGoals();
    reloadHabits();
    reloadHealth();
    reloadStats();
  }

  // ------------------------------------------------------------ mutations

  Future<void> _afterMutation() async {
    reloadAll();
    // Push eagerly when online; failures simply stay queued.
    unawaited(sync.sync(manual: false));
  }

  Future<void> saveTask(Task t) async {
    repos.saveTask(t);
    await _afterMutation();
  }

  Future<void> removeTask(Task t) async {
    repos.deleteTask(t);
    await _afterMutation();
  }

  Future<void> saveProject(Project p) async {
    repos.saveProject(p);
    await _afterMutation();
  }

  Future<void> removeProject(Project p) async {
    repos.deleteProject(p);
    await _afterMutation();
  }

  Future<void> saveNote(Note n) async {
    repos.saveNote(n);
    await _afterMutation();
  }

  Future<void> removeNote(Note n) async {
    repos.deleteNote(n);
    await _afterMutation();
  }

  Future<void> saveEvent(CalEvent e) async {
    repos.saveEvent(e);
    await _afterMutation();
  }

  Future<void> removeEvent(CalEvent e) async {
    repos.deleteEvent(e);
    await _afterMutation();
  }

  Future<void> saveTransaction(Transaction t) async {
    repos.saveTransaction(t);
    await _afterMutation();
  }

  Future<void> removeTransaction(Transaction t) async {
    repos.deleteTransaction(t);
    await _afterMutation();
  }

  Future<void> saveAccount(Account a) async {
    repos.saveAccount(a);
    await _afterMutation();
  }

  Future<void> removeAccount(Account a) async {
    repos.deleteAccount(a);
    await _afterMutation();
  }

  Future<void> saveContact(Contact c) async {
    repos.saveContact(c);
    await _afterMutation();
  }

  Future<void> removeContact(Contact c) async {
    repos.deleteContact(c);
    await _afterMutation();
  }

  Future<void> saveGoal(Goal g) async {
    repos.saveGoal(g);
    await _afterMutation();
  }

  Future<void> removeGoal(Goal g) async {
    repos.deleteGoal(g);
    await _afterMutation();
  }

  Future<void> saveHabit(Habit h) async {
    repos.saveHabit(h);
    await _afterMutation();
  }

  Future<void> removeHabit(Habit h) async {
    repos.deleteHabit(h);
    await _afterMutation();
  }

  /// Tick or untick today's check-in for [h]; returns the new state.
  Future<bool> toggleHabit(Habit h) async {
    final done = repos.toggleHabitToday(h);
    reloadHabits();
    return done;
  }

  Future<void> saveHealthLog(HealthLog hl) async {
    repos.saveHealthLog(hl);
    await _afterMutation();
  }

  Future<void> removeHealthLog(HealthLog hl) async {
    repos.deleteHealthLog(hl);
    await _afterMutation();
  }

  /// Persists the monthly budget (a plain setting, not a synced entity).
  Future<void> setBudget(double value) async {
    repos.setMonthlyBudget(value);
    notifyListeners();
  }

  Future<void> readNotification(String id) async {
    repos.markNotificationRead(id);
    reloadNotifications();
  }

  Future<void> readAllNotifications() async {
    repos.markAllNotificationsRead();
    reloadNotifications();
  }

  /// Inserts a system notification (used by reminders and sync events).
  Future<void> notify({
    required String title,
    String body = '',
    String kind = 'system',
    String? refType,
    String? refId,
  }) async {
    repos.addNotification(AppNotification(
      id: newId(),
      kind: kind,
      title: title,
      body: body,
      refType: refType,
      refId: refId,
      createdAt: nowIso(),
      updatedAt: nowIso(),
    ));
    reloadNotifications();
  }

  /// Global search across tasks, projects, notes, events and finance.
  List<SearchHit> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final hits = <SearchHit>[];

    bool match(List<String> fields) =>
        fields.any((f) => f.toLowerCase().contains(q));

    for (final t in repos.tasks(search: q)) {
      hits.add(SearchHit(
        type: 'task',
        title: t.title,
        subtitle: t.status == 'done' ? 'انجام‌شده' : 'کار',
        id: t.id,
      ));
    }
    for (final p in repos.projects()) {
      if (match([p.name, p.description, p.objective])) {
        hits.add(SearchHit(
          type: 'project',
          title: p.name,
          subtitle: 'پروژه',
          id: p.id,
        ));
      }
    }
    for (final n in repos.notes(search: q)) {
      hits.add(SearchHit(
        type: 'note',
        title: n.title,
        subtitle: 'یادداشت',
        id: n.id,
      ));
    }
    for (final e in events) {
      if (match([e.title, e.location, e.notes])) {
        hits.add(SearchHit(
          type: 'event',
          title: e.title,
          subtitle: 'رویداد',
          id: e.id,
        ));
      }
    }
    for (final t in repos.transactions(search: q)) {
      hits.add(SearchHit(
        type: 'transaction',
        title: t.description.isEmpty ? t.category : t.description,
        subtitle: 'تراکنش مالی',
        id: t.id,
      ));
    }
    for (final c in contacts) {
      if (match([c.name, c.phone, c.email])) {
        hits.add(SearchHit(
          type: 'contact',
          title: c.name,
          subtitle: 'مخاطب',
          id: c.id,
        ));
      }
    }
    return hits;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Half-open-ish date range used by the finance filters.
class DateTimeRangeLike {
  const DateTimeRangeLike({required this.from, required this.to});

  /// `yyyy-MM-dd` inclusive bounds.
  final String from;
  final String to;
}

class SearchHit {
  const SearchHit({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.id,
  });

  final String type; // task | project | note | event | transaction | contact
  final String title;
  final String subtitle;
  final String id;
}
