import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../editors.dart';
import '../shell_helpers.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Health & lifestyle — sleep, stress, fitness, nutrition and mood.
///
/// AMIR OS records what the user tells it and reports trends. It makes no
/// medical claims and offers no diagnosis.
class HealthPage extends StatelessWidget {
  const HealthPage({super.key});

  static const _metrics = [
    ('sleep', 'خواب', Icons.nightlight_outlined, 'ساعت'),
    ('weight', 'وزن', Icons.monitor_weight_outlined, 'کیلو'),
    ('stress', 'استرس', Icons.bolt_outlined, 'از ۱۰'),
    ('energy', 'انرژی', Icons.battery_charging_full_outlined, 'از ۱۰'),
    ('steps', 'گام', Icons.directions_walk_outlined, 'قدم'),
    ('exercise', 'ورزش', Icons.fitness_center_outlined, 'دقیقه'),
    ('water', 'آب', Icons.water_drop_outlined, 'لیتر'),
    ('meditation', 'مدیتیشن', Icons.self_improvement_outlined, 'دقیقه'),
  ];

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final logs = scope.data.healthLogs;
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('سلامت و سبک زندگی',
                    style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              AmosButton(
                label: 'ثبت',
                icon: Icons.add,
                onPressed: () => openHealthEditor(context),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.sm),
          Text('میانگین هفت روز اخیر', style: AmosType.caption),
          const SizedBox(height: AmosSpacing.sm),
          Wrap(
            spacing: AmosSpacing.sm,
            runSpacing: AmosSpacing.sm,
            children: [
              for (final (key, label, icon, unit) in _metrics)
                _MetricTile(
                  metric: key,
                  label: label,
                  icon: icon,
                  unit: unit,
                  average: _avg(logs, key, weekAgo),
                ),
            ],
          ),
          const SizedBox(height: AmosSpacing.xl),
          SectionHeader('روند', icon: Icons.show_chart_outlined),
          if (logs.isEmpty)
            EmptyState(
              icon: Icons.favorite_outline,
              title: 'هنوز چیزی ثبت نکرده‌اید',
              message:
                  'خواب، وزن، استرس، انرژی و ورزش خود را ثبت کنید تا روند '
                  'هفت روزه و سی‌روزهٔ شما همین‌جا ساخته شود.',
              actionLabel: 'ثبت سلامت',
              onAction: () => openHealthEditor(context),
            )
          else ...[
            for (final (key, label, icon, unit) in _metrics) ...[
              if (_series(logs, key, now).isNotEmpty) ...[
                _TrendRow(
                  label: label,
                  unit: unit,
                  values: _series(logs, key, now),
                ),
                const SizedBox(height: AmosSpacing.sm),
              ],
            ],
            const SizedBox(height: AmosSpacing.sm),
            SectionHeader('آخرین ثبت‌ها', icon: Icons.history_outlined),
            Container(
              decoration: AmosGlass.box(),
              child: Column(
                children: [
                  for (var i = 0; i < logs.length && i < 8; i++) ...[
                    if (i > 0)
                      const Divider(indent: 14, endIndent: 14),
                    _LogRow(log: logs[i]),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AmosSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AmosSpacing.lg),
            decoration: AmosGlass.box(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline,
                    size: 15, color: AmosColors.info),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'این بخش صرفاً روند داده‌هایی را نشان می‌دهد که خودتان '
                    'ثبت کرده‌اید. هیچ توصیه یا تشخیص پزشکی ارائه نمی‌شود؛ '
                    'برای تصمیم سلامتی به متخصص مراجعه کنید.',
                    style: AmosType.caption,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static double? _avg(List<HealthLog> logs, String metric, DateTime from) {
    final rows = logs.where(
        (l) => l.metric == metric && _parse(l.day).isAfter(from));
    if (rows.isEmpty) return null;
    final sum = rows.fold<double>(0, (s, r) => s + r.value);
    return sum / rows.length;
  }

  /// Oldest-first series of the last 14 points for [metric].
  static List<double> _series(List<HealthLog> logs, String metric, DateTime now) {
    final rows = logs
        .where((l) => l.metric == metric)
        .toList()
      ..sort((a, b) => a.day.compareTo(b.day));
    final cut = rows.length > 14 ? rows.sublist(rows.length - 14) : rows;
    return cut.map((r) => r.value).toList();
  }

  static DateTime _parse(String day) => DateTime.tryParse(day) ?? DateTime(1970);
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.metric,
    required this.label,
    required this.icon,
    required this.unit,
    required this.average,
  });

  final String metric;
  final String label;
  final IconData icon;
  final String unit;
  final double? average;

  String _fmt(double v) => v == v.roundToDouble()
      ? Fmt.toFa(v.round())
      : Fmt.toFa(v.toStringAsFixed(1));

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      child: MetricCard(
        label: label,
        icon: icon,
        value: average == null ? '—' : _fmt(average!),
        caption: average == null ? 'ثبت نشده' : unit,
        accent: average == null ? AmosColors.textMuted : AmosColors.primary,
      ),
    );
  }
}

class _TrendRow extends StatelessWidget {
  const _TrendRow({
    required this.label,
    required this.unit,
    required this.values,
  });

  final String label;
  final String unit;
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final last = values.last;

    return GlassCard(
      padding: const EdgeInsets.symmetric(
          horizontal: AmosSpacing.lg, vertical: AmosSpacing.md),
      child: Row(
        children: [
          SizedBox(
            width: 74,
            child: Text(label, style: AmosType.bodySmall),
          ),
          Expanded(
            child: SizedBox(
              height: 34,
              child: SparklineBars(values: values, height: 34),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 64,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  last == last.roundToDouble()
                      ? Fmt.toFa(last.round())
                      : Fmt.toFa(last.toStringAsFixed(1)),
                  style: AmosType.h3.copyWith(fontSize: 14),
                ),
                Text(
                  min == max
                      ? unit
                      : '${_s(min)}–${_s(max)}',
                  style: AmosType.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _s(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.log});

  final HealthLog log;

  static const _labels = {
    'sleep': 'خواب',
    'weight': 'وزن',
    'stress': 'استرس',
    'energy': 'انرژی',
    'steps': 'گام',
    'exercise': 'ورزش',
    'water': 'آب',
    'meditation': 'مدیتیشن',
  };

  @override
  Widget build(BuildContext context) {
    final value = log.value == log.value.roundToDouble()
        ? Fmt.toFa(log.value.round())
        : Fmt.toFa(log.value.toStringAsFixed(1));

    return InkWell(
      onTap: () => openHealthEditor(context, log: log),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Icon(_iconFor(log.metric),
                size: 16, color: AmosColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(_labels[log.metric] ?? log.metric,
                  style: AmosType.bodySmall),
            ),
            if (log.note.isNotEmpty) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(log.note,
                    style: AmosType.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
            ],
            Text(value, style: AmosType.h3.copyWith(fontSize: 14)),
            const SizedBox(width: 8),
            Text(Fmt.jalali(DateTime.tryParse(log.day) ?? DateTime.now()),
                style: AmosType.caption),
          ],
        ),
      ),
    );
  }

  static IconData _iconFor(String m) => switch (m) {
        'sleep' => Icons.nightlight_outlined,
        'weight' => Icons.monitor_weight_outlined,
        'stress' => Icons.bolt_outlined,
        'energy' => Icons.battery_charging_full_outlined,
        'steps' => Icons.directions_walk_outlined,
        'exercise' => Icons.fitness_center_outlined,
        'water' => Icons.water_drop_outlined,
        'meditation' => Icons.self_improvement_outlined,
        _ => Icons.favorite_outline,
      };
}
