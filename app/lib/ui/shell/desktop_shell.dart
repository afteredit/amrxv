import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../state/app_scope.dart';
import '../pages/dashboard/dashboard_page.dart';
import '../pages/assistant/assistant_page.dart';
import '../pages/hub/hubs.dart';
import '../pages/shell_helpers.dart';
import '../widgets/common.dart';
import 'compact_shell.dart';

/// Navigation destination model shared by desktop and mobile shells.
class NavItem {
  const NavItem({
    required this.id,
    required this.fa,
    required this.en,
    required this.icon,
    required this.builder,
    this.phase = 1,
  });

  final String id;
  final String fa;
  final String en;
  final IconData icon;
  final Widget Function(BuildContext) builder;

  /// Kept for future staged rollouts; every item is 1 (shipped) today.
  final int phase;
}

/// NOVA's five primary destinations.
///
/// The previous build exposed eleven sections at all times. NOVA collapses
/// them into five: each domain that naturally belongs together shares a tab
/// and is presented inside it as a segmented row. Nothing is removed — it is
/// grouped, so the primary bar stays readable and the four things a person
/// opens every day are always one tap away.
final List<NavItem> kNavItems = [
  NavItem(
    id: 'home',
    fa: 'خانه',
    en: 'Home',
    icon: Icons.home_outlined,
    builder: (_) => const DashboardPage(),
  ),
  NavItem(
    id: 'plan',
    fa: 'برنامه',
    en: 'Plan',
    icon: Icons.calendar_today_outlined,
    builder: (_) => const LifePlannerHub(),
  ),
  NavItem(
    id: 'work',
    fa: 'فضای کار',
    en: 'Workspace',
    icon: Icons.workspaces_outlined,
    builder: (_) => const BusinessHub(),
  ),
  NavItem(
    id: 'stats',
    fa: 'آمار',
    en: 'Stats',
    icon: Icons.insights_outlined,
    builder: (_) => const StatsHub(),
  ),
  NavItem(
    id: 'more',
    fa: 'بیشتر',
    en: 'More',
    icon: Icons.grid_view_outlined,
    builder: (_) => const MoreHub(),
  ),
];

/// Desktop command center: fixed right-hand sidebar (RTL), content on the
/// left. Never a phone layout stretched horizontally.
class DesktopShell extends StatefulWidget {
  const DesktopShell({super.key});

  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  String _current = 'home';

  void _go(String id) => setState(() => _current = id);

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final width = MediaQuery.sizeOf(context).width;

    // Below 900px the desktop layout collapses to the compact shell.
    if (width < 900) return const CompactShell();

    final item =
        kNavItems.firstWhere((n) => n.id == _current, orElse: () => kNavItems.first);
    final pending = scope.sync.status.pendingCount;

    return Scaffold(
      body: Row(
        textDirection: TextDirection.rtl,
        children: [
          // ------------------------------------------------ right sidebar
          Container(
            width: 248,
            decoration: const BoxDecoration(
              color: AmosColors.surface,
              border: const Border(
                left: BorderSide(color: AmosColors.border),
              ),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _BrandHeader(),
                  const SizedBox(height: AmosSpacing.sm),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      children: [
                        for (final n in kNavItems)
                          _SidebarTile(
                            item: n,
                            selected: n.id == _current,
                            onTap: () => _go(n.id),
                          ),
                      ],
                    ),
                  ),
                  const Divider(indent: 12, endIndent: 12),
                  _SyncFooter(pending: pending, scope: scope),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          // ------------------------------------------------ content
          Expanded(
            child: Container(
              color: AmosColors.background,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TopBar(item: item, scope: scope),
                  Expanded(child: item.builder(context)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AmosColors.primary,
                  borderRadius: BorderRadius.circular(AmosRadius.sm),
                ),
                child: const Text(
                  'A',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              const Text(
                'AMIR OS',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.2,
                  color: AmosColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'CONTROL YOUR LIFE.',
            style: AmosType.caption.copyWith(letterSpacing: 1.6),
          ),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AmosColors.primary : AmosColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? AmosColors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AmosRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AmosRadius.md),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AmosRadius.md),
              border: selected
                  ? Border.all(color: AmosColors.primary.withOpacity(.55))
                  : null,
            ),
            child: Row(
              children: [
                Icon(item.icon, size: 17, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fa,
                        style: AmosType.bodySmall.copyWith(
                          color: selected
                              ? AmosColors.textPrimary
                              : AmosColors.textPrimary.withOpacity(.82),
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        item.en,
                        style: AmosType.caption.copyWith(fontSize: 9.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.item, required this.scope});

  final NavItem item;
  final dynamic scope;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: AmosSpacing.lg),
      decoration: const BoxDecoration(
        color: AmosColors.surface,
        border: Border(bottom: BorderSide(color: AmosColors.border)),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Icon(item.icon, size: 17, color: AmosColors.primary),
          const SizedBox(width: 9),
          Text(item.fa, style: AmosType.h3),
          const SizedBox(width: 8),
          Text('/ ${item.en}', style: AmosType.caption),
          const Spacer(),
          IconButton(
            tooltip: 'جستجوی سراسری',
            onPressed: () => openGlobalSearch(context),
            icon: const Icon(Icons.search, size: 19),
          ),
          IconButton(
            tooltip: 'دستیار',
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(builder: (_) => const AssistantPage()),
            ),
            icon: const Icon(Icons.auto_awesome_outlined, size: 19),
          ),
          IconButton(
            tooltip: 'اعلان‌ها',
            onPressed: () => openNotifications(context),
            icon: Badge(
              isLabelVisible: scope.data.unreadNotifications > 0,
              label: Text(Fmt.toFa(scope.data.unreadNotifications)),
              backgroundColor: AmosColors.primary,
              textColor: Colors.white,
              child: const Icon(Icons.notifications_none, size: 20),
            ),
          ),
          const SizedBox(width: 6),
          const _Clock(),
        ],
      ),
    );
  }
}

class _Clock extends StatefulWidget {
  const _Clock();

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    Future.doWhile(() async {
      await Future<void>.delayed(const Duration(seconds: 20));
      if (!mounted) return false;
      setState(() => _now = DateTime.now());
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final j = Jalali.fromDateTime(_now);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AmosColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AmosRadius.sm),
        border: Border.all(color: AmosColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(Fmt.clock(_now), style: AmosType.bodySmall.copyWith(
            color: AmosColors.textPrimary, fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          Text(
            '${j.day} ${Jalali.monthNamesFa[j.month - 1]} ${Fmt.toFa(j.year)}',
            style: AmosType.caption,
          ),
        ],
      ),
    );
  }
}

class _SyncFooter extends StatelessWidget {
  const _SyncFooter({required this.pending, required this.scope});

  final int pending;
  final dynamic scope;

  @override
  Widget build(BuildContext context) {
    final st = scope.sync.status;
    final label = st.busy
        ? 'در حال همگام‌سازی…'
        : pending > 0
            ? '${Fmt.toFa(pending)} تغییر در صف'
            : (st.serverReachable ? 'همگام‌شده' : 'آفلاین');
    final color = st.busy
        ? AmosColors.info
        : pending > 0
            ? AmosColors.warning
            : (st.serverReachable ? AmosColors.success : AmosColors.textMuted);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(child: Text(label, style: AmosType.caption)),
            ],
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: st.busy
                  ? null
                  : () => scope.sync.sync(manual: true),
              icon: const Icon(Icons.sync, size: 14),
              label: Text('همگام‌سازی دستی',
                  style: AmosType.caption.copyWith(
                      color: AmosColors.textPrimary, fontSize: 11.5)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 9),
                side: const BorderSide(color: AmosColors.borderStrong),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
