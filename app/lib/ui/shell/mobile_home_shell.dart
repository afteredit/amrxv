import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/theme_style.dart';
import '../../data/models.dart';
import '../../state/app_scope.dart';
import '../pages/assistant/assistant_page.dart';
import '../pages/editors.dart';
import '../pages/hub/hubs.dart';
import '../pages/planner/planner_page.dart';
import '../pages/search/global_search_page.dart';
import '../pages/shell_helpers.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'app_drawer.dart';

/// Android-only root: launcher home + app drawer + command center, with a
/// bottom navigation bar as required by the spec.
class AndroidHomeShell extends StatefulWidget {
  const AndroidHomeShell({super.key});

  @override
  State<AndroidHomeShell> createState() => _AndroidHomeShellState();
}

class _AndroidHomeShellState extends State<AndroidHomeShell> {
  int _index = 0;

  /// Opens the real installed-app drawer. It is a route rather than a tab:
  /// NOVA's primary bar has exactly five destinations and the drawer is a
  /// launcher surface that belongs on top of them, not beside them.
  void _openDrawer() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: AmosStyleScope.tokens.scaffold,
          body: const AppDrawerTab(),
        ),
      ),
    );
  }

  void _openSearch() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => const GlobalSearchPage()),
    );
  }

  void _openAssistant() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => const AssistantPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(onOpenDrawer: _openDrawer),
      const LifePlannerHub(),
      const BusinessHub(),
      const StatsHub(),
      const MoreHub(),
    ];
    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Global actions. Search and the assistant must be reachable from
          // every tab, so they sit above the page rather than inside one —
          // except on Home, which already carries a full-width search field.
          if (_index != 0)
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    Text(
                      pages[_index] is MoreHub ? 'بیشتر' : _tabLabel(_index),
                      style: AmosType.h3.copyWith(fontSize: 15),
                    ),
                    const Spacer(),
                    _GlobalAction(
                      icon: Icons.search,
                      tooltip: 'جست‌وجوی سراسری',
                      onTap: _openSearch,
                    ),
                    const SizedBox(width: 6),
                    _GlobalAction(
                      icon: Icons.auto_awesome_outlined,
                      tooltip: 'دستیار',
                      onTap: _openAssistant,
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: IndexedStack(index: _index, children: pages)),
        ],
      ),
      bottomNavigationBar: GlassPanel(
        radius: AmosStyleScope.tokens.navRadius,
        color: AmosStyleScope.tokens.navFill,
        border: const Border(top: BorderSide(color: AmosGlass.edge)),
        child: SafeArea(
          child: SizedBox(
            height: 60,
            child: Row(
              children: [
                _tab(0, Icons.home_outlined, 'خانه'),
                _tab(1, Icons.calendar_today_outlined, 'برنامه'),
                _tab(2, Icons.workspaces_outlined, 'فضای کار'),
                _tab(3, Icons.insights_outlined, 'آمار'),
                _tab(4, Icons.grid_view_outlined, 'بیشتر'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _tabLabel(int i) => switch (i) {
        1 => 'برنامه',
        2 => 'فضای کار',
        3 => 'آمار',
        _ => 'خانه',
      };

  Widget _tab(int i, IconData icon, String label) {
    final selected = i == _index;
    final color = selected ? AmosColors.primary : AmosColors.textMuted;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _index = i),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 21, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: AmosType.caption.copyWith(
                color: color,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The launcher home screen: clock, Jalali date, search bar, widgets.
class _HomeTab extends StatefulWidget {
  const _HomeTab({this.onOpenDrawer});

  /// Swipe-up on the home screen opens the drawer — the gesture every
  /// launcher user already has in muscle memory.
  final VoidCallback? onOpenDrawer;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    Future.doWhile(() async {
      await Future<void>.delayed(const Duration(seconds: 15));
      if (!mounted) return false;
      setState(() => _now = DateTime.now());
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final prefs = scope.data.launcherPrefs;

    return SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.deferToChild,
        onVerticalDragEnd: (d) {
          if (!prefs.swipeUpOpensDrawer) return;
          // A committed upward flick, not a scroll that started here.
          if ((d.primaryVelocity ?? 0) < -650) widget.onOpenDrawer?.call();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _NovaMark(),
                    const SizedBox(height: 8),
                    _ClockBlock(now: _now),
                    const SizedBox(height: 16),
                    const _GreetingCard(),
                    const SizedBox(height: 12),
                    const _TodayTasks(),
                    const SizedBox(height: 18),
                    const _HomeSearchBar(),
                    if (prefs.showSuggestions &&
                        scope.data.suggestedApps.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      SuggestedStrip(
                        apps: scope.data.suggestedApps,
                        prefs: prefs,
                        onLaunch: (app) async {
                          final ok =
                              await AppDrawerController.launch(app.packageName);
                          if (ok) scope.data.recordLaunch(app.packageName);
                        },
                      ),
                    ],
                    const SizedBox(height: 18),
                    const _HomeWidgets(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The identity mark. Cherry is allowed in exactly one place on this
/// screen — a logomark is identity, not decoration — and this is it.
class _NovaMark extends StatelessWidget {
  const _NovaMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AmosColors.primary,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Text(
            'N',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'NOVA',
          style: AmosType.h3.copyWith(
            letterSpacing: 4,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// Time first — one large number, one quiet line of date under it. A home
/// screen that opens with a metric grid is a report, not a home screen.
class _ClockBlock extends StatelessWidget {
  const _ClockBlock({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final j = Jalali.fromDateTime(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Fmt.clock(now),
          style: AmosType.display.copyWith(
            fontSize: 62,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.5,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${Jalali.weekdayNamesFa[(now.weekday + 1) % 7]}، '
          '${j.day} ${Jalali.monthNamesFa[j.month - 1]} ${Fmt.toFa(j.year)}',
          style: AmosType.h3.copyWith(
            color: AmosColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// One line for the person, one for the day, and a single affordance.
/// The name stays in the text colour: the signature red is reserved for
/// states that need it, not for making a greeting look designed.
class _GreetingCard extends StatelessWidget {
  const _GreetingCard();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final hour = now.hour;
    final greeting =
        hour < 12 ? 'صبح بخیر' : (hour < 18 ? 'عصر بخیر' : 'شب بخیر');
    final user = scope.auth.session?.username ?? '';

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.isEmpty ? greeting : '$greeting، $user',
                  style: AmosType.h2,
                ),
                const SizedBox(height: 5),
                Text(
                  'امروز را مهم بگذران.',
                  style: AmosType.bodySmall.copyWith(
                    color: AmosColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _NeumorphCircle(
            icon: Icons.arrow_forward,
            onTap: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(builder: (_) => const PlannerPage()),
            ),
          ),
        ],
      ),
    );
  }
}

/// A raised circular control. The dual shadow comes from the active style's
/// tokens, so under Neumorphism it lifts off the canvas with no outline at
/// all — and under every other style it takes that style's own depth.
class _NeumorphCircle extends StatelessWidget {
  const _NeumorphCircle({this.onTap, required this.icon});

  final VoidCallback? onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: AmosGlass.box(radius: AmosRadius.pill),
      child: Icon(icon, size: 20, color: AmosColors.textPrimary),
    );
    if (onTap == null) return body;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: body,
    );
  }
}

/// Today's tasks, laid out the way the reference lays them out: a state
/// marker down the leading edge, a count, a progress line, then the rows.
/// Cherry appears twice here and both times it means something — the
/// completed state, and the progress toward it.
class _TodayTasks extends StatelessWidget {
  const _TodayTasks();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final today = Fmt.isoDate(DateTime.now());
    final tasks = scope.repos.tasksByDate(today);
    if (tasks.isEmpty) return const SizedBox.shrink();

    final done = tasks.where((t) => t.isDone).length;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 3,
            decoration: BoxDecoration(
              color: AmosColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('وظایف امروز', style: AmosType.h3),
                    const Spacer(),
                    Text(
                      '${Fmt.toFa(done)} / ${Fmt.toFa(tasks.length)}',
                      style: AmosType.caption.copyWith(
                        color: AmosColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ProgressBar(done / tasks.length, color: AmosColors.primary),
                const SizedBox(height: 4),
                for (final t in tasks.take(5)) _TaskCheck(task: t),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A task you can tick from the home screen. Ticking is the one state
/// change this page owns, so it is the one place the signature colour fires.
class _TaskCheck extends StatelessWidget {
  const _TaskCheck({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        final next = Task(
          id: task.id,
          title: task.title,
          notes: task.notes,
          projectId: task.projectId,
          category: task.category,
          priority: task.priority,
          status: task.isDone ? 'todo' : 'done',
          startDate: task.startDate,
          dueDate: task.dueDate,
          scheduledTime: task.scheduledTime,
          recurring: task.recurring,
          parentId: task.parentId,
          completedAt: task.isDone ? null : nowIso(),
          createdAt: task.createdAt,
          updatedAt: task.updatedAt,
          version: task.version,
          deleted: task.deleted,
        );
        scope.data.saveTask(next);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                color: task.isDone ? AmosColors.primary : Colors.transparent,
                border: Border.all(
                  color: task.isDone
                      ? AmosColors.primary
                      : AmosColors.borderStrong,
                  width: 1.5,
                ),
              ),
              child: task.isDone
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AmosType.body.copyWith(
                  decoration:
                      task.isDone ? TextDecoration.lineThrough : null,
                  color: task.isDone
                      ? AmosColors.textMuted
                      : AmosColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _HomeSearchBar extends StatelessWidget {
  const _HomeSearchBar();

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openGlobalSearch(context),
      borderRadius: BorderRadius.circular(AmosRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        decoration: AmosGlass.box(radius: AmosRadius.pill),
        child: Row(
          children: [
            const Icon(Icons.search, size: 18, color: AmosColors.textMuted),
            const SizedBox(width: 10),
            Text('جستجو در AMIR OS…', style: AmosType.bodySmall),
            const Spacer(),
            const Icon(Icons.mic_none, size: 17, color: AmosColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _HomeWidgets extends StatelessWidget {
  const _HomeWidgets();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TodayWidget(),
        SizedBox(height: 12),
        _QuickActions(),
      ],
    );
  }
}

class _TodayWidget extends StatelessWidget {
  const _TodayWidget();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final todaysTasks = scope.repos.tasksByDate(today);
    final upcoming = scope.data.events.take(3).toList();

    return Container(
      decoration: AmosGlass.box(radius: AmosRadius.md),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.today_outlined,
                  size: 15, color: AmosColors.primary),
              const SizedBox(width: 7),
              Text('امروز', style: AmosType.h3.copyWith(fontSize: 14)),
              const Spacer(),
              StatusPill('${Fmt.toFa(todaysTasks.length)} کار'),
            ],
          ),
          const SizedBox(height: 12),
          if (todaysTasks.isEmpty && upcoming.isEmpty)
            Text('برای امروز چیزی ثبت نشده است', style: AmosType.bodySmall)
          else ...[
            for (final t in todaysTasks.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      t.isDone
                          ? Icons.check_circle
                          : (t.isOverdue
                              ? Icons.error_outline
                              : Icons.radio_button_unchecked),
                      size: 16,
                      color: t.isDone
                          ? AmosColors.success
                          : (t.isOverdue
                              ? AmosColors.error
                              : AmosColors.textMuted),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        t.title,
                        style: AmosType.bodySmall.copyWith(
                          color: AmosColors.textPrimary,
                          decoration: t.isDone ? TextDecoration.lineThrough : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (t.scheduledTime != null)
                      Text(t.scheduledTime!, style: AmosType.caption),
                  ],
                ),
              ),
            if (upcoming.isNotEmpty) ...[
              const Divider(height: 18),
              for (final e in upcoming)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: [
                      const Icon(Icons.event_outlined,
                          size: 15, color: AmosColors.info),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(e.title,
                            style: AmosType.bodySmall, maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text(Fmt.clock(e.start), style: AmosType.caption),
                    ],
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AmosGlass.box(radius: AmosRadius.md),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt_outlined,
                  size: 15, color: AmosColors.primary),
              const SizedBox(width: 7),
              Text('دسترسی سریع', style: AmosType.h3.copyWith(fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickButton(
                  icon: Icons.add_task,
                  label: 'کار جدید',
                  // Straight to the editor: a quick action should not make
                  // the user navigate a tab to reach the thing they asked for.
                  onTap: () => openTaskEditor(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickButton(
                  icon: Icons.event_note_outlined,
                  label: 'رویداد',
                  onTap: () => openEventEditor(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickButton(
                  icon: Icons.notifications_active_outlined,
                  label: 'اعلان‌ها',
                  onTap: () => openNotifications(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  const _QuickButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AmosRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: AmosColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AmosRadius.md),
          border: Border.all(color: AmosColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 19, color: AmosColors.primary),
            const SizedBox(height: 6),
            Text(label, style: AmosType.caption.copyWith(fontSize: 10.5)),
          ],
        ),
      ),
    );
  }
}

/// A round icon button in the global action row. Deliberately quiet —
/// these are utilities, not destinations, so they never take the signature
/// red unless pressed.
class _GlobalAction extends StatelessWidget {
  const _GlobalAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AmosColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AmosColors.border),
          ),
          child: Icon(icon, size: 17, color: AmosColors.textSecondary),
        ),
      ),
    );
  }
}
