import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Reports — every tile and every panel below is computed from SQLite.
/// Nothing here is estimated, mocked or held back for a later phase.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();

    final thisMonth = scope.repos.totals(
      from: Fmt.isoDate(DateTime(now.year, now.month, 1)),
      to: Fmt.isoDate(DateTime(now.year, now.month + 1, 0)),
    );
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);
    final lastMonthEnd = DateTime(now.year, now.month, 0);
    final lastMonth = scope.repos.totals(
      from: Fmt.isoDate(lastMonthStart),
      to: Fmt.isoDate(lastMonthEnd),
    );

    final taskTotal = scope.data.tasks.length;
    final taskDone = scope.data.tasks.where((t) => t.isDone).length;
    final overdue = scope.data.tasks.where((t) => t.isOverdue).length;

    final expenseDelta = lastMonth.expense == 0
        ? 0.0
        : ((thisMonth.expense - lastMonth.expense) / lastMonth.expense) * 100;

    // Last 7 days of expenses for the sparkline.
    final daily = scope.repos.expenseByDay(
      from: Fmt.isoDate(now.subtract(const Duration(days: 6))),
      to: Fmt.isoDate(now),
    );
    final byDay = {for (final d in daily) d.date: d.amount};
    final spark = <double>[];
    final labels = <String>[];
    for (var i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key = Fmt.isoDate(d);
      spark.add(byDay[key] ?? 0);
      labels.add(Jalali.weekdayNamesFa[(d.weekday + 1) % 7][0]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!compact) ...[
          Row(
            children: [
              Expanded(
                child: Text('گزارش‌ها',
                    style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              StatusPill('داده‌های واقعی محلی',
                  color: AmosColors.success, filled: true),
            ],
          ),
          const SizedBox(height: AmosSpacing.lg),
        ],
        GridView.count(
          crossAxisCount: isCompact(context) ? 2 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AmosSpacing.md,
          crossAxisSpacing: AmosSpacing.md,
          childAspectRatio: isCompact(context) ? 1.7 : 1.9,
          children: [
            MetricCard(
              label: 'هزینه این ماه',
              value: Fmt.compact(thisMonth.expense),
              icon: Icons.trending_down,
              accent: AmosColors.error,
              caption: expenseDelta == 0
                  ? 'بدون مقایسه'
                  : '${expenseDelta > 0 ? '+' : ''}${Fmt.toFa(expenseDelta.toStringAsFixed(0))}٪ نسبت به ماه قبل',
            ),
            MetricCard(
              label: 'درآمد این ماه',
              value: Fmt.compact(thisMonth.income),
              icon: Icons.trending_up,
              accent: AmosColors.success,
              caption: 'ماه جاری',
            ),
            MetricCard(
              label: 'نرخ انجام کارها',
              value: taskTotal == 0
                  ? '—'
                  : '${Fmt.toFa(((taskDone / taskTotal) * 100).round())}٪',
              icon: Icons.track_changes_outlined,
              accent: AmosColors.info,
              caption: '${Fmt.toFa(taskDone)} از ${Fmt.toFa(taskTotal)}',
            ),
            MetricCard(
              label: 'کارهای عقب‌افتاده',
              value: Fmt.toFa(overdue),
              icon: Icons.warning_amber_outlined,
              accent: overdue > 0 ? AmosColors.error : AmosColors.success,
              caption: 'نیازمند اقدام',
            ),
          ],
        ),
        const SizedBox(height: AmosSpacing.lg),
        PanelCard(
          title: 'هزینه ۷ روز اخیر',
          icon: Icons.show_chart_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SparklineBars(
                values: spark,
                labels: labels,
                color: AmosColors.primary,
              ),
              const SizedBox(height: 10),
              Text(
                'مجموع: ${Fmt.compact(spark.fold<double>(0, (s, v) => s + v))}',
                style: AmosType.caption,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: AmosSpacing.lg),
        const SizedBox(height: AmosSpacing.lg),
        const _CashFlowPanel(),
        const SizedBox(height: AmosSpacing.lg),
        const _RatioPanel(),
        const SizedBox(height: AmosSpacing.lg),
        const _ProjectsPanel(),
        const SizedBox(height: AmosSpacing.lg),
        const _ContactsPanel(),
        const SizedBox(height: AmosSpacing.lg),
        const _HealthPanel(),
        const SizedBox(height: AmosSpacing.lg),
        const _GrowthPanel(),
      ],
    );
  }
}

// ------------------------------------------------------------- reports

/// 6-month cash flow: income, expense and net per month.
class _CashFlowPanel extends StatelessWidget {
  const _CashFlowPanel();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final rows = <({String label, double income, double expense})>[];
    for (var i = 5; i >= 0; i--) {
      final start = DateTime(now.year, now.month - i, 1);
      final end = DateTime(now.year, now.month - i + 1, 0);
      final t = scope.repos
          .totals(from: Fmt.isoDate(start), to: Fmt.isoDate(end));
      rows.add((
        label: '${Fmt.toFa(start.month)}/${Fmt.toFa(start.year % 100)}',
        income: t.income,
        expense: t.expense,
      ));
    }

    return PanelCard(
      title: 'جریان نقد — ۶ ماه اخیر',
      icon: Icons.account_balance_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 62,
                    child: Text(r.label, style: AmosType.caption),
                  ),
                  Expanded(
                    child: ProgressBar(
                      r.income == 0 ? 0 : r.income / (r.income + r.expense),
                      height: 8,
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 76,
                    child: Text(Fmt.compact(r.income),
                        style: AmosType.bodySmall,
                        textAlign: TextAlign.end),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 76,
                    child: Text(Fmt.compact(r.expense),
                        style: AmosType.caption,
                        textAlign: TextAlign.end),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              _Legend(color: AmosColors.primary, label: 'درآمد'),
              const SizedBox(width: 14),
              _Legend(color: AmosColors.textMuted, label: 'هزینه'),
              const Spacer(),
              Text('نوار: سهم درآمد', style: AmosType.caption),
            ],
          ),
        ],
      ),
    );
  }
}

/// Savings rate, expense ratio and net for the last three months.
class _RatioPanel extends StatelessWidget {
  const _RatioPanel();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final from = DateTime(now.year, now.month - 3, 1);
    final t = scope.repos
        .totals(from: Fmt.isoDate(from), to: Fmt.isoDate(now));

    final savings = t.income == 0 ? null : t.income - t.expense;
    final savingsRate =
        t.income == 0 ? null : (savings! / t.income) * 100;
    final expenseRatio =
        t.income == 0 ? null : (t.expense / t.income) * 100;

    return PanelCard(
      title: 'نسبت‌های مالی — ۳ ماه اخیر',
      icon: Icons.donut_small_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Row('درآمد', Fmt.money(t.income)),
          _Row('هزینه', Fmt.money(t.expense)),
          _Row('خالص', Fmt.money(savings ?? 0)),
          _Row(
            'نرخ پس‌انداز',
            savingsRate == null
                ? 'درآمدی ثبت نشده'
                : '${Fmt.toFa(savingsRate.toStringAsFixed(1))}٪',
            highlight: savingsRate != null && savingsRate >= 20,
          ),
          _Row(
            'نسبت هزینه به درآمد',
            expenseRatio == null
                ? '—'
                : '${Fmt.toFa(expenseRatio.toStringAsFixed(1))}٪',
          ),
          const SizedBox(height: 8),
          Text(
            'قاعدهٔ ساده: زیر ٪۷۵ هزینه و بالای ٪۲۰ پس‌انداز. '
            'این یک معیار شخصی است، توصیهٔ مالی نیست.',
            style: AmosType.caption,
          ),
        ],
      ),
    );
  }
}

/// Project health: counts, average progress, budgets and task load.
class _ProjectsPanel extends StatelessWidget {
  const _ProjectsPanel();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final projects = scope.data.projects;
    final active = projects.where((p) => p.status == 'active').toList();
    final avg = projects.isEmpty
        ? 0.0
        : projects.fold<double>(0, (s, p) => s + p.progress) /
            projects.length;
    final budget =
        projects.fold<double>(0, (s, p) => s + p.budget);

    final load = <String, int>{};
    for (final t in scope.data.tasks) {
      if (t.projectId == null) continue;
      load[t.projectId!] = (load[t.projectId!] ?? 0) + 1;
    }
    final named = <(String, int)>[];
    for (final e in load.entries) {
      final name = scope.repos.project(e.key)?.name;
      if (name != null) named.add((name, e.value));
    }
    named.sort((a, b) => b.$2.compareTo(a.$2));

    return PanelCard(
      title: 'گزارش پروژه‌ها',
      icon: Icons.workspaces_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Row('کل پروژه‌ها', Fmt.toFa(projects.length)),
          _Row('فعال', Fmt.toFa(active.length)),
          _Row('میانگین پیشرفت', '${Fmt.toFa(avg.round())}٪'),
          _Row('مجموع بودجه', Fmt.money(budget)),
          if (named.isNotEmpty) ...[
            const Divider(height: 18),
            Text('بار کاری هر پروژه', style: AmosType.caption),
            const SizedBox(height: 6),
            for (final (name, n) in named.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(name, style: AmosType.bodySmall)),
                    Text('${Fmt.toFa(n)} کار', style: AmosType.caption),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Contacts broken down by category.
class _ContactsPanel extends StatelessWidget {
  const _ContactsPanel();

  static const _labels = {
    'personal': 'شخصی',
    'business': 'کسب‌وکار',
    'artist': 'هنری',
    'customer': 'مشتری',
    'supplier': 'تأمین‌کننده',
  };

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final counts = <String, int>{};
    for (final c in scope.data.contacts) {
      counts[c.category] = (counts[c.category] ?? 0) + 1;
    }
    final total = scope.data.contacts.length;
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return PanelCard(
      title: 'گزارش مخاطبین',
      icon: Icons.people_outline,
      child: total == 0
          ? Text('مخاطبی ثبت نشده است.', style: AmosType.bodySmall)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Row('کل مخاطبین', Fmt.toFa(total)),
                const SizedBox(height: 8),
                for (final e in entries.take(6)) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(_labels[e.key] ?? e.key,
                              style: AmosType.bodySmall),
                        ),
                        ProgressBar(e.value / total, height: 6),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 44,
                          child: Text(Fmt.toFa(e.value),
                              style: AmosType.caption,
                              textAlign: TextAlign.end),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

/// Health averages over the last 30 days — trends only, no diagnosis.
class _HealthPanel extends StatelessWidget {
  const _HealthPanel();

  static const _metrics = [
    ('sleep', 'خواب (ساعت)'),
    ('stress', 'استرس (۱–۱۰)'),
    ('energy', 'انرژی (۱–۱۰)'),
    ('exercise', 'ورزش (دقیقه)'),
  ];

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final from = DateTime.now().subtract(const Duration(days: 30));

    final rows = <(String, String)>[];
    for (final (key, label) in _metrics) {
      final logs = scope.data.healthLogs.where(
          (l) => l.metric == key && DateTime.tryParse(l.day)!.isAfter(from));
      if (logs.isEmpty) continue;
      final avg =
          logs.fold<double>(0, (s, l) => s + l.value) / logs.length;
      rows.add((
        label,
        avg == avg.roundToDouble()
            ? Fmt.toFa(avg.round())
            : Fmt.toFa(avg.toStringAsFixed(1)),
      ));
    }

    return PanelCard(
      title: 'گزارش سلامت — ۳۰ روز اخیر',
      icon: Icons.favorite_outline,
      child: rows.isEmpty
          ? Text(
              'در ۳۰ روز اخیر ثبتی ندارید. از بخش «سلامت و سبک زندگی» '
              'شروع کنید.',
              style: AmosType.bodySmall,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, value) in rows) _Row(label, value),
                const SizedBox(height: 8),
                Text(
                  'میانگین داده‌هایی که خودتان ثبت کرده‌اید؛ '
                  'بدون هیچ تفسیر پزشکی.',
                  style: AmosType.caption,
                ),
              ],
            ),
    );
  }
}

/// Month-over-month growth for income, expense and task output.
class _GrowthPanel extends StatelessWidget {
  const _GrowthPanel();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();

    ({double income, double expense}) month(int back) {
      final start = DateTime(now.year, now.month - back, 1);
      final end = DateTime(now.year, now.month - back + 1, 0);
      return scope.repos.totals(
          from: Fmt.isoDate(start), to: Fmt.isoDate(end));
    }

    final cur = month(0);
    final prev = month(1);

    String delta(double a, double b) {
      if (b == 0) return a == 0 ? '—' : 'جدید';
      final d = ((a - b) / b) * 100;
      final sign = d > 0 ? '+' : '';
      return '$sign${Fmt.toFa(d.toStringAsFixed(0))}٪';
    }

    final doneThisMonth = scope.data.tasks
        .where((t) =>
            t.isDone &&
            t.completedAt != null &&
            DateTime.tryParse(t.completedAt!)!
                .isAfter(DateTime(now.year, now.month, 1)))
        .length;

    return PanelCard(
      title: 'رشد ماهانه',
      icon: Icons.insights_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Row('درآمد', delta(cur.income, prev.income)),
          _Row('هزینه', delta(cur.expense, prev.expense)),
          _Row('کارهای تمام‌شدهٔ این ماه', Fmt.toFa(doneThisMonth)),
          const SizedBox(height: 8),
          Text(
            'درصد تغییر نسبت به ماه قبل؛ ماه اولِ استفاده مقایسه‌ای ندارد.',
            style: AmosType.caption,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AmosType.bodySmall),
          Text(
            value,
            style: AmosType.h3.copyWith(
              fontSize: 14,
              color: highlight ? AmosColors.success : AmosType.h3.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: AmosType.caption),
      ],
    );
  }
}
