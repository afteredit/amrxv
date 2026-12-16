import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../core/theme_style.dart';
import '../../widgets/common.dart';
import '../assistant/assistant_page.dart';
import '../calendar/calendar_page.dart';
import '../dashboard/dashboard_page.dart';
import '../finance/finance_page.dart';
import '../goals/goals_page.dart';
import '../habits/habits_page.dart';
import '../health/health_page.dart';
import '../knowledge/notes_page.dart';
import '../more/more_page.dart';
import '../planner/planner_page.dart';
import '../reports/reports_page.dart';
import '../settings/settings_page.dart';
import '../shell_helpers.dart';
import 'hub_scaffold.dart';

/// NOVA's five-tab navigation.
///
/// The eleven always-visible sections of the previous build collapse into
/// five destinations. Each hub owns the domains that naturally belong
/// together and presents them as a segmented row, so nothing is hidden — it
/// is simply grouped. Global search and the assistant sit outside the tabs
/// entirely and are reachable from every screen.
class LifePlannerHub extends StatelessWidget {
  const LifePlannerHub({super.key});

  @override
  Widget build(BuildContext context) {
    return const HubScaffold(
      title: 'برنامه',
      subtitle: 'تقویم، وظایف و عادت‌های روزانه',
      tabs: [
        HubTab(
          label: 'تقویم',
          icon: Icons.calendar_today_outlined,
          builder: _calendar,
        ),
        HubTab(
          label: 'وظایف',
          icon: Icons.checklist_outlined,
          builder: _planner,
        ),
        HubTab(
          label: 'عادت‌ها',
          icon: Icons.repeat_outlined,
          builder: _habits,
        ),
      ],
    );
  }
}

Widget _calendar() => const CalendarPage();
Widget _planner() => const PlannerPage();
Widget _habits() => const HabitsPage();

class BusinessHub extends StatelessWidget {
  const BusinessHub({super.key});

  @override
  Widget build(BuildContext context) {
    return const HubScaffold(
      title: 'فضای کار',
      subtitle: 'پروژه‌ها، مخاطبین و تحلیل عملکرد',
      tabs: [
        HubTab(
          label: 'پروژه‌ها',
          icon: Icons.workspaces_outlined,
          builder: _projects,
        ),
        HubTab(
          label: 'مخاطبین',
          icon: Icons.people_outline,
          builder: _contacts,
        ),
        HubTab(
          label: 'تحلیل',
          icon: Icons.insights_outlined,
          builder: _analytics,
        ),
      ],
    );
  }
}

Widget _projects() => const ProjectsPage();
Widget _contacts() => const ContactsPage();
Widget _analytics() =>
    const DashboardPage(initialMode: DashboardMode.analytics);

class StatsHub extends StatelessWidget {
  const StatsHub({super.key});

  @override
  Widget build(BuildContext context) {
    return const HubScaffold(
      title: 'آمار',
      subtitle: 'مالی و گزارش‌های عملکرد',
      tabs: [
        HubTab(
          label: 'مالی',
          icon: Icons.account_balance_wallet_outlined,
          builder: _finance,
        ),
        HubTab(
          label: 'گزارش‌ها',
          icon: Icons.bar_chart_outlined,
          builder: _reports,
        ),
      ],
    );
  }
}

Widget _finance() => const FinancePage();
Widget _reports() => const ReportsPage();

/// «بیشتر» — everything that is genuinely secondary, in one glance.
///
/// This is the only tab that is a menu rather than a workspace, which is
/// exactly what makes the other four readable: the primary bar carries the
/// four things a person opens every day.
class MoreHub extends StatelessWidget {
  const MoreHub({super.key});

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('بیشتر', style: AmosType.h1.copyWith(fontSize: 21)),
          const SizedBox(height: 4),
          Text('سایر ابزارها و بخش‌های تخصصی', style: AmosType.bodySmall),
          const SizedBox(height: AmosSpacing.lg),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AmosSpacing.md,
            crossAxisSpacing: AmosSpacing.md,
            childAspectRatio: 1.35,
            children: [
              _HubTile(
                icon: Icons.flag_outlined,
                title: 'اهداف',
                caption: 'رشد و پیشرفت',
                onTap: () => _push(context, const GoalsPage()),
              ),
              _HubTile(
                icon: Icons.favorite_outline,
                title: 'سلامت',
                caption: 'عادت و تندرستی',
                onTap: () => _push(context, const HealthPage()),
              ),
              _HubTile(
                icon: Icons.menu_book_outlined,
                title: 'دانش',
                caption: 'یادداشت و اطلاعات',
                onTap: () => _push(context, const NotesPage()),
              ),
              _HubTile(
                icon: Icons.auto_awesome_outlined,
                title: 'دستیار',
                caption: 'فرمان و تحلیل',
                onTap: () => _push(context, const AssistantPage()),
              ),
              _HubTile(
                icon: Icons.dashboard_outlined,
                title: 'داشبورد',
                caption: 'مرکز فرماندهی',
                onTap: () => _push(context, const DashboardPage()),
              ),
              _HubTile(
                icon: Icons.settings_outlined,
                title: 'تنظیمات',
                caption: 'کنترل سیستم',
                onTap: () => _push(context, const SettingsPage()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => page));
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.title,
    required this.caption,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = AmosStyleScope.tokens;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(t.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AmosGlass.box(radius: t.radiusMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AmosColors.primarySoft,
                borderRadius: BorderRadius.circular(t.radiusSm),
              ),
              child: Icon(icon, size: 18, color: AmosColors.primary),
            ),
            const Spacer(),
            Text(
              title,
              style: AmosType.body.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(caption, style: AmosType.caption),
          ],
        ),
      ),
    );
  }
}
