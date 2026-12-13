import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Reports — Phase 1 ships real, data-backed summary tiles; the deeper
/// analytics are explicitly marked as Phase 2 (no fake numbers anywhere).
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
        PanelCard(
          title: 'گزارش‌های فاز ۲',
          icon: Icons.insights_outlined,
          trailing: Text('فاز ۲', style: AmosType.caption),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('این گزارش‌ها هنوز پیاده‌سازی نشده‌اند:', style: AmosType.bodySmall),
              const SizedBox(height: 8),
              for (final r in const [
                'گزارش جریان نقد (CASH FLOW)',
                'گزارش درآمد/هزینه',
                'نسبت مالی (پس‌انداز، سرمایه‌گذاری، هزینه ثابت)',
                'گزارش پروژه‌ها (تعداد، پیشرفت، درآمد)',
                'گزارش مخاطبین',
                'گزارش سلامت، بهره‌وری، تجربه‌های سفر',
                'گزارش رشد ماهانه',
                'گزارش سهم زمان‌بندی هر پروژه',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    children: [
                      const Icon(Icons.circle,
                          size: 5, color: AmosColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(r,
                            style: AmosType.bodySmall
                                .copyWith(color: AmosColors.textSecondary)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                'بدون داده‌سازی کاذب؛ فقط زمانی اضافه می‌شوند که واقعاً محاسبه شوند.',
                style: AmosType.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
