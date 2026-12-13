import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/charts.dart';
import '../../widgets/rows.dart';
import '../editors.dart';

/// "More" hub — Phase 1 sections work for real; the rest are honest
/// placeholders that name the phase instead of faking functionality.
class MorePage extends StatelessWidget {
  const MorePage({super.key, this.section});

  /// Optional deep link: goals | health | ai.
  final String? section;

  @override
  Widget build(BuildContext context) {
    if (section == 'goals') return const _PhaseTwoPage(
        title: 'اهداف',
        icon: Icons.flag_outlined,
        items: [
          'اهداف کوتاه‌مدت / میان‌مدت / بلندمدت',
          'KPI و درصد پیشرفت',
          'تقویم بازه زمانی هدف',
          'مرتبط‌سازی هدف با پروژه، کار و عادت',
          'گزارش وضعیت اهداف',
        ],
        phase: 2);

    if (section == 'health')
      return const _PhaseTwoPage(
        title: 'سلامت و سبک زندگی',
        icon: Icons.favorite_outline,
        items: [
          'خواب، استرس، آمادگی جسمانی',
          'تغذیه و وزن',
          'عادت‌های سلامت',
          'مدیتیشن، انرژی، یادداشت سلامت',
          'گزارش سلامت (بدون ادعای تشخیص پزشکی)',
        ],
        phase: 2,
      );

    if (section == 'ai')
      return const _PhaseTwoPage(
        title: 'دستیار هوشمند',
        icon: Icons.auto_awesome_outlined,
        items: [
          'تقویم خودکار (پیشنهاد زمان وظایف)',
          'اولویت‌بندی کارها و هشدار افت پیشرفت',
          'جمع‌بندی روز و هفته',
          'خلاصه یادداشت‌ها',
          'توصیه هدف‌محور',
          'تصویرسازی اهداف با تولید تصویر (نیازمند کلید API)',
          'پیشنهاد بودجه بر اساس تاریخچه مالی',
        ],
        phase: 3,
      );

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
            decoration: BoxDecoration(
              color: AmosColors.surface,
              borderRadius: BorderRadius.circular(AmosRadius.md),
              border: Border.all(color: AmosColors.border),
            ),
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
                      '${Fmt.toFa(scope.data.contacts.length)} مخاطب · جزئیات CRM در فاز ۲',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const ContactsPage()),
                  ),
                ),
                const Divider(indent: 50, endIndent: 14),
                _MoreTile(
                  icon: Icons.flag_outlined,
                  title: 'اهداف',
                  subtitle: 'فاز ۲',
                  badge: 'فاز ۲',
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
                  subtitle: 'فاز ۲',
                  badge: 'فاز ۲',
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
            decoration: BoxDecoration(
              color: AmosColors.surface,
              borderRadius: BorderRadius.circular(AmosRadius.md),
              border: Border.all(color: AmosColors.border),
            ),
            child: Column(
              children: [
                _MoreTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'گزارش‌های مالی',
                  subtitle: 'خلاصه‌های واقعی + فهرست فاز ۲',
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const _FinanceReportsPage()),
                  ),
                ),
                const Divider(indent: 50, endIndent: 14),
                _MoreTile(
                  icon: Icons.auto_awesome_outlined,
                  title: 'دستیار هوشمند',
                  subtitle: 'فاز ۳',
                  badge: 'فاز ۳',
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

class _PhaseTwoPage extends StatelessWidget {
  const _PhaseTwoPage({
    required this.title,
    required this.icon,
    required this.items,
    required this.phase,
  });

  final String title;
  final IconData icon;
  final List<String> items;
  final int phase;

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AmosColors.warning),
              const SizedBox(width: 9),
              Expanded(child: Text(title, style: AmosType.h1.copyWith(fontSize: 20))),
              StatusPill('فاز ${Fmt.toFa(phase)}', color: AmosColors.warning, filled: true),
            ],
          ),
          const SizedBox(height: AmosSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AmosSpacing.lg),
            decoration: BoxDecoration(
              color: AmosColors.surface,
              borderRadius: BorderRadius.circular(AmosRadius.md),
              border: const Border(
                top: BorderSide(color: AmosColors.border),
                bottom: BorderSide(color: AmosColors.border),
                left: BorderSide(color: AmosColors.border),
                right: BorderSide(color: AmosColors.warning, width: 3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('این بخش هنوز ساخته نشده است', style: AmosType.h3),
                const SizedBox(height: 8),
                Text(
                  'برای شفافیت، هیچ داده یا دکمه جعلی اینجا قرار داده نمی‌شود. '
                  'آنچه در فاز ${Fmt.toFa(phase)} پیاده‌سازی خواهد شد:',
                  style: AmosType.bodySmall,
                ),
                const SizedBox(height: 12),
                for (final i in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.radio_button_unchecked,
                            size: 14, color: AmosColors.textMuted),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(i, style: AmosType.bodySmall),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AmosSpacing.lg),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_forward, size: 16),
            label: const Text('بازگشت'),
          ),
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
      backgroundColor: AmosColors.background,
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
                  decoration: BoxDecoration(
                    color: AmosColors.surface,
                    borderRadius: BorderRadius.circular(AmosRadius.md),
                    border: Border.all(color: AmosColors.border),
                  ),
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
      backgroundColor: AmosColors.background,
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
                        decoration: BoxDecoration(
                          color: AmosColors.surface,
                          borderRadius:
                              BorderRadius.circular(AmosRadius.md),
                          border: Border.all(color: AmosColors.border),
                        ),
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
      backgroundColor: AmosColors.background,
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
              decoration: BoxDecoration(
                color: AmosColors.surface,
                borderRadius: BorderRadius.circular(AmosRadius.md),
                border: Border.all(color: AmosColors.border),
              ),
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
            Container(
              padding: const EdgeInsets.all(AmosSpacing.lg),
              decoration: BoxDecoration(
                color: AmosColors.surface,
                borderRadius: BorderRadius.circular(AmosRadius.md),
                border: const Border(
                  top: BorderSide(color: AmosColors.border),
                  bottom: BorderSide(color: AmosColors.border),
                  left: BorderSide(color: AmosColors.border),
                  right: BorderSide(color: AmosColors.warning, width: 3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('گزارش جریان نقد (فاز ۲)',
                          style: AmosType.h3),
                      const SizedBox(width: 8),
                      StatusPill('فاز ۲', color: AmosColors.warning),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'گزارش جریان نقد با ماه‌های گذشته، دسته‌بندی پرداخت‌ها و '
                    'نسبت پس‌انداز در فاز ۲ اضافه می‌شود. در حال حاضر فقط '
                    'داده‌های واقعی ماه جاری در بالا نمایش داده می‌شود.',
                    style: AmosType.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
