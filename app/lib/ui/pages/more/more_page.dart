import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../core/theme_style.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/charts.dart';
import '../../widgets/rows.dart';
import '../editors.dart';
import '../assistant/assistant_page.dart';
import '../goals/goals_page.dart';
import '../health/health_page.dart';
import '../habits/habits_page.dart';

/// "More" hub — every section opens a real page.
class MorePage extends StatelessWidget {
  const MorePage({super.key, this.section});

  /// Optional deep link: goals | health | ai.
  final String? section;

  @override
  Widget build(BuildContext context) {
    if (section == 'goals') return const GoalsPage();
    if (section == 'health') return const HealthPage();
    if (section == 'ai') return const AssistantPage();

    return const _MainMorePage();
  }
}

class _MainMorePage extends StatelessWidget {
  const _MainMorePage();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('بیشتر', style: AmosType.h1.copyWith(fontSize: 20)),
          const SizedBox(height: AmosSpacing.lg),
          SectionHeader('کارها و پروژه‌ها', icon: Icons.checklist_outlined),
          Container(
            decoration: AmosGlass.box(radius: AmosRadius.md),
            child: Column(
              children: [
                _MoreTile(
                  icon: Icons.workspaces_outlined,
                  title: 'پروژه‌ها',
                  subtitle: '${Fmt.toFa(scope.data.projects.length)} پروژه ثبت شده',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const ProjectsPage()),
                  ),
                ),
                const Divider(indent: 50, endIndent: 14),
                _MoreTile(
                  icon: Icons.people_outline,
                  title: 'مخاطبین و CRM',
                  subtitle:
                      '${Fmt.toFa(scope.data.contacts.length)} مخاطب ثبت شده',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const ContactsPage()),
                  ),
                ),
                const Divider(indent: 50, endIndent: 14),
                _MoreTile(
                  icon: Icons.flag_outlined,
                  title: 'اهداف',
                  subtitle:
                      '${Fmt.toFa(scope.data.goals.length)} هدف · کوتاه، میان و بلندمدت',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                        builder: (_) =>
                            const MorePage(section: 'goals')),
                  ),
                ),
                const Divider(indent: 50, endIndent: 14),
                _MoreTile(
                  icon: Icons.favorite_outline,
                  title: 'سلامت و سبک زندگی',
                  subtitle:
                      '${Fmt.toFa(scope.data.healthLogs.length)} ثبت · خواب، وزن، استرس',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                        builder: (_) =>
                            const MorePage(section: 'health')),
                  ),
                ),
              ],
            ),
          ),
          SectionHeader('دانش و گزارش', icon: Icons.menu_book_outlined),
          Container(
            decoration: AmosGlass.box(radius: AmosRadius.md),
            child: Column(
              children: [
                _MoreTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'گزارش‌های مالی',
                  subtitle: 'جریان نقد، نسبت مالی و سهم دسته‌ها',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const _FinanceReportsPage()),
                  ),
                ),
                const Divider(indent: 50, endIndent: 14),
                _MoreTile(
                  icon: Icons.auto_awesome_outlined,
                  title: 'دستیار هوشمند',
                  subtitle: 'برنامهٔ امروز، اولویت‌ها و پیشنهاد بودجه',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const MorePage(section: 'ai')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AmosColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AmosRadius.sm),
                border: Border.all(color: AmosColors.border),
              ),
              child: Icon(icon, size: 17, color: AmosColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AmosType.bodySmall.copyWith(
                      color: AmosColors.textPrimary,
                      fontWeight: FontWeight.w600)),
                  Text(subtitle, style: AmosType.caption),
                ],
              ),
            ),
            if (badge != null) StatusPill(badge!, color: AmosColors.warning),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_left,
                size: 18, color: AmosColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Six-month cash flow: income and expense per month plus the savings rate.
/// Every number comes from `transactions` — nothing is estimated.
class _CashFlowPanel extends StatelessWidget {
  const _CashFlowPanel();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();

    final months = <({String label, double income, double expense})>[];
    for (var i = 5; i >= 0; i--) {
      final start = DateTime(now.year, now.month - i, 1);
      final end = DateTime(now.year, now.month - i + 1, 0);
      final t = scope.repos
          .totals(from: Fmt.isoDate(start), to: Fmt.isoDate(end));
      months.add((
        label: Fmt.toFa(start.month),
        income: t.income,
        expense: t.expense,
      ));
    }

    final totalIncome = months.fold<double>(0, (s, m) => s + m.income);
    final totalExpense = months.fold<double>(0, (s, m) => s + m.expense);
    final net = totalIncome - totalExpense;
    final rate = totalIncome == 0 ? null : (net / totalIncome) * 100;

    return Container(
      padding: const EdgeInsets.all(AmosSpacing.lg),
      decoration: AmosGlass.box(sheen: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('گزارش جریان نقد — ۶ ماه اخیر', style: AmosType.h3),
              const SizedBox(width: 8),
              StatusPill('واقعی', color: AmosColors.success, filled: true),
            ],
          ),
          const SizedBox(height: 12),
          DetailRow('کل درآمد', Fmt.money(totalIncome),
              icon: Icons.trending_up),
          DetailRow('کل هزینه', Fmt.money(totalExpense),
              icon: Icons.trending_down),
          DetailRow('خالص جریان', Fmt.money(net),
              icon: Icons.account_balance_wallet_outlined),
          DetailRow(
            'نرخ پس‌انداز',
            rate == null
                ? 'درآمدی ثبت نشده'
                : '${Fmt.toFa(rate.toStringAsFixed(1))}٪',
            icon: Icons.savings_outlined,
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 110,
            child: BarChart(
              data: [
                for (final m in months)
                  BarDatum(label: m.label, value: m.income),
              ],
              formatValue: Fmt.compact,
            ),
          ),
          const SizedBox(height: 4),
          Text('میله‌ها: درآمد ماهانه', style: AmosType.caption),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ Projects

class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final projects = scope.data.projects;

    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      appBar: AppBar(
        title: Text('پروژه‌ها', style: AmosType.h3.copyWith(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'پروژه جدید',
            onPressed: () => openProjectEditor(context),
            icon: const Icon(Icons.add, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openProjectEditor(context),
        backgroundColor: AmosColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('پروژه جدید'),
      ),
      body: projects.isEmpty
          ? EmptyState(
              icon: Icons.workspaces_outline,
              title: 'پروژه‌ای ثبت نشده',
              message: 'پروژه‌های خود را اضافه کنید تا کارها و هزینه‌ها به آن‌ها پیوند بخورند.',
              actionLabel: 'پروژه جدید',
              onAction: () => openProjectEditor(context),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AmosSpacing.lg),
              itemCount: projects.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final p = projects[i];
                final taskCount = scope.repos
                    .tasks(projectId: p.id)
                    .length;
                return Container(
                  decoration: AmosGlass.box(radius: AmosRadius.md),
                  padding: const EdgeInsets.all(AmosSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Color(int.parse(
                                  p.color.replaceFirst('#', '0xFF'),
                                  radix: 16)),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: AmosType.h3),
                                Text(
                                  projectStatusLabel(p.status) +
                                      ' · ${Fmt.toFa(taskCount)} کار',
                                  style: AmosType.caption,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'ویرایش',
                            onPressed: () =>
                                openProjectEditor(context, project: p),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                        ],
                      ),
                      if (p.description.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(p.description, style: AmosType.bodySmall),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: ProgressBar(p.progress / 100)),
                          const SizedBox(width: 10),
                          Text('${Fmt.toFa(p.progress)}٪',
                              style: AmosType.caption),
                        ],
                      ),
                      if (p.objective.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        DetailRow('هدف', p.objective, icon: Icons.flag_outlined),
                      ],
                      if (p.dueDate != null)
                        DetailRow('پایان',
                            Fmt.jalali(DateTime.tryParse(p.dueDate!) ??
                                DateTime.now()),
                            icon: Icons.event_outlined),
                      if (p.budget > 0)
                        DetailRow('بودجه', Fmt.money(p.budget),
                            icon: Icons.account_balance_wallet_outlined),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// ------------------------------------------------------------ Contacts

class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key});

  static const _categories = [
    ('all', 'همه'),
    ('personal', 'شخصی'),
    ('business', 'کسب‌وکار'),
    ('artist', 'هنری'),
    ('customer', 'مشتری'),
    ('supplier', 'تأمین‌کننده'),
  ];

  @override
  Widget build(BuildContext context) => _ContactShell(categories: _categories);
}

class _ContactShell extends StatefulWidget {
  const _ContactShell({required this.categories});

  final List<(String, String)> categories;

  @override
  State<_ContactShell> createState() => _ContactShellState();
}

class _ContactShellState extends State<_ContactShell> {
  String _cat = 'all';
  String _query = '';
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Subscribes this route to store changes so the list refreshes live.
    final scope = AppScope.of(context);
    final list = scope.repos.contacts(
      category: _cat == 'all' ? null : _cat,
      search: _query.isEmpty ? null : _query,
    );

    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      appBar: AppBar(
        title: Text('مخاطبین',
            style: AmosType.h3.copyWith(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'مخاطب جدید',
            onPressed: () => openContactEditor(context),
            icon: const Icon(Icons.person_add_alt_outlined, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openContactEditor(context),
        backgroundColor: AmosColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('مخاطب جدید'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AmosSearchField(
              controller: _ctrl,
              hint: 'جستجوی نام، تلفن یا ایمیل…',
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          const SizedBox(height: 10),
          ChipBar<String>(
            options: [for (final c in widget.categories) c.$1],
            selected: _cat,
            onSelect: (v) => setState(() => _cat = v),
            labelOf: (v) => widget.categories
                .firstWhere((c) => c.$1 == v)
                .$2,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: list.isEmpty
                ? EmptyState(
                    icon: Icons.people_outline,
                    title: 'مخاطبی نیست',
                    message: 'مخاطبین خود را برای ساخت CRM اضافه کنید.',
                    actionLabel: 'مخاطب جدید',
                    onAction: () => openContactEditor(context),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                    itemCount: list.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final c = list[i];
                      return Container(
                        decoration: AmosGlass.box(radius: AmosRadius.md),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: AmosColors.surfaceRaised,
                              foregroundColor: AmosColors.primary,
                              child: Text(
                                c.name.isEmpty
                                    ? '?'
                                    : c.name.substring(0, 1),
                                style: AmosType.h3.copyWith(fontSize: 14),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(c.name,
                                      style: AmosType.bodySmall.copyWith(
                                          color: AmosColors.textPrimary,
                                          fontWeight: FontWeight.w600)),
                                  if (c.phone.isNotEmpty ||
                                      c.email.isNotEmpty)
                                    Text(
                                      [c.phone, c.email]
                                          .where((x) => x.isNotEmpty)
                                          .join(' · '),
                                      style: AmosType.caption,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ),
                            StatusPill(Fmt.categoryFa(c.category)),
                            IconButton(
                              tooltip: 'ویرایش',
                              onPressed: () =>
                                  openContactEditor(context, contact: c),
                              icon: const Icon(Icons.edit_outlined,
                                  size: 17,
                                  color: AmosColors.textMuted),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------- Finance reports

class _FinanceReportsPage extends StatelessWidget {
  const _FinanceReportsPage();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();

    final thisMonth = scope.repos.totals(
      from: Fmt.isoDate(DateTime(now.year, now.month, 1)),
      to: Fmt.isoDate(DateTime(now.year, now.month + 1, 0)),
    );
    final savingsRate = thisMonth.income == 0
        ? null
        : ((thisMonth.income - thisMonth.expense) / thisMonth.income) * 100;

    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      appBar: AppBar(
        title: Text('گزارش‌های مالی',
            style: AmosType.h3.copyWith(fontSize: 16)),
      ),
      body: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AmosSpacing.lg),
              decoration: AmosGlass.box(radius: AmosRadius.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('خلاصه ماه جاری', style: AmosType.h3),
                  const SizedBox(height: 12),
                  DetailRow('درآمد', Fmt.money(thisMonth.income),
                      icon: Icons.trending_up),
                  DetailRow('هزینه', Fmt.money(thisMonth.expense),
                      icon: Icons.trending_down),
                  DetailRow(
                    'خالص',
                    Fmt.money(thisMonth.income - thisMonth.expense),
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                  DetailRow(
                    'نرخ پس‌انداز',
                    savingsRate == null
                        ? 'درآمدی ثبت نشده'
                        : '${Fmt.toFa(savingsRate.toStringAsFixed(1))}٪',
                    icon: Icons.savings_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AmosSpacing.lg),
            const _CashFlowPanel(),
          ],
        ),
      ),
    );
  }
}
