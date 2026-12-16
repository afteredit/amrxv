import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/theme_style.dart';
import '../../state/app_scope.dart';
import '../pages/dashboard/dashboard_page.dart';
import '../pages/settings/settings_page.dart';
import '../pages/shell_helpers.dart';
import '../widgets/common.dart';
import 'app_drawer.dart';
import 'compact_shell.dart';

/// Android-only root: launcher home + app drawer + command center, with a
/// bottom navigation bar as required by the spec.
class AndroidHomeShell extends StatefulWidget {
  const AndroidHomeShell({super.key});

  @override
  State<AndroidHomeShell> createState() => _AndroidHomeShellState();
}

class _AndroidHomeShellState extends State<AndroidHomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(onOpenDrawer: () => setState(() => _index = 1)),
      const AppDrawerTab(),
      const CompactShell(initialIndex: 0, embedded: true),
      const SettingsPage(),
    ];
    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      body: IndexedStack(index: _index, children: pages),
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
                _tab(1, Icons.apps_outlined, 'برنامه‌ها'),
                _tab(2, Icons.dashboard_outlined, 'مرکز فرمان'),
                _tab(3, Icons.settings_outlined, 'تنظیمات'),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
          // A committed upward flick, not a scroll that happened to start here.
          if ((d.primaryVelocity ?? 0) < -650) widget.onOpenDrawer?.call();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ClockBlock(now: _now),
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

class _ClockBlock extends StatelessWidget {
  const _ClockBlock({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final j = Jalali.fromDateTime(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          Fmt.clock(now),
          style: const TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w200,
            color: AmosColors.textPrimary,
            height: 1.1,
            letterSpacing: 2,
            fontFamily: 'Vazirmatn',
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${Jalali.weekdayNamesFa[(now.weekday + 1) % 7]}، '
          '${j.day} ${Jalali.monthNamesFa[j.month - 1]} ${Fmt.toFa(j.year)}',
          style: AmosType.bodySmall.copyWith(fontSize: 13),
        ),
        Text(
          Fmt.gregorian(now),
          style: AmosType.caption.copyWith(fontSize: 10.5),
        ),
      ],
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
        decoration: BoxDecoration(
          color: AmosColors.surface,
          borderRadius: BorderRadius.circular(AmosRadius.pill),
          border: Border.all(color: AmosColors.border),
        ),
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
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CompactShell(initialIndex: 1),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickButton(
                  icon: Icons.event_note_outlined,
                  label: 'رویداد',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CompactShell(initialIndex: 2),
                    ),
                  ),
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
