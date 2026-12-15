import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../editors.dart';
import '../shell_helpers.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Goals board — short / mid / long horizons, live progress, real CRUD.
///
/// Short / mid / long horizons, live progress, real CRUD.
class GoalsPage extends StatelessWidget {
  const GoalsPage({super.key});

  static const _horizons = [
    ('short', 'کوتاه‌مدت', Icons.bolt_outlined),
    ('mid', 'میان‌مدت', Icons.route_outlined),
    ('long', 'بلندمدت', Icons.mountain_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final goals = scope.data.goals;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('اهداف',
                    style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              AmosButton(
                label: 'هدف جدید',
                icon: Icons.add,
                onPressed: () => openGoalEditor(context),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.sm),
          if (goals.isEmpty)
            EmptyState(
              icon: Icons.flag_outlined,
              title: 'هنوز هدفی ثبت نکرده‌اید',
              message:
                  'اهداف کوتاه‌مدت، میان‌مدت و بلندمدت خود را اضافه کنید تا '
                  'پیشرفت آن‌ها کنار کارها و پروژه‌هایتان دیده شود.',
              actionLabel: 'هدف جدید',
              onAction: () => openGoalEditor(context),
            )
          else
            for (final (key, label, icon) in _horizons) ...[
              _HorizonSection(
                title: label,
                icon: icon,
                goals: goals.where((g) => g.horizon == key).toList(),
                empty: 'هدفی در این بازه نیست',
              ),
              const SizedBox(height: AmosSpacing.lg),
            ],
        ],
      ),
    );
  }
}

class _HorizonSection extends StatelessWidget {
  const _HorizonSection({
    required this.title,
    required this.icon,
    required this.goals,
    required this.empty,
  });

  final String title;
  final IconData icon;
  final List<Goal> goals;
  final String empty;

  @override
  Widget build(BuildContext context) {
    if (goals.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title, icon: icon),
          Container(
            padding: const EdgeInsets.all(AmosSpacing.lg),
            decoration: AmosGlass.box(),
            child: Text(empty, style: AmosType.caption),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title,
          icon: icon,
          action: StatusPill('${Fmt.toFa(goals.length)} مورد'),
        ),
        for (final g in goals) ...[
          const SizedBox(height: AmosSpacing.sm),
          _GoalCard(goal: g),
        ],
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final Goal goal;

  static String _statusFa(String v) => switch (v) {
        'paused' => 'متوقف',
        'done' => 'تمام‌شده',
        'dropped' => 'رهاشده',
        _ => 'فعال',
      };

  static Color _statusColor(String v) => switch (v) {
        'done' => AmosColors.success,
        'dropped' => AmosColors.error,
        'paused' => AmosColors.warning,
        _ => AmosColors.primary,
      };

  static String _categoryFa(String v) => switch (v) {
        'career' => 'شغلی',
        'finance' => 'مالی',
        'health' => 'سلامت',
        'learning' => 'یادگیری',
        'project' => 'پروژه',
        _ => 'شخصی',
      };

  @override
  Widget build(BuildContext context) {
    final due = goal.dueAt == null
        ? null
        : DateTime.tryParse(goal.dueAt!);
    final overdue = due != null &&
        !goal.isDone &&
        due.isBefore(DateTime.now());

    return GlassCard(
      onTap: () => openGoalEditor(context, goal: goal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.title,
                  style: AmosType.h3.copyWith(
                    decoration:
                        goal.isDone ? TextDecoration.lineThrough : null,
                    color: goal.isDone
                        ? AmosColors.textSecondary
                        : AmosColors.textPrimary,
                  ),
                ),
              ),
              StatusPill(_statusFa(goal.status),
                  color: _statusColor(goal.status), filled: goal.isDone),
              const SizedBox(width: 6),
              Icon(Icons.chevron_left,
                  size: 18, color: AmosColors.textMuted),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: ProgressBar(goal.progressFraction)),
              const SizedBox(width: 10),
              Text('${Fmt.toFa(goal.progress)}٪',
                  style: AmosType.caption),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.sell_outlined,
                  size: 13, color: AmosColors.textMuted),
              const SizedBox(width: 5),
              Text(_categoryFa(goal.category), style: AmosType.caption),
              const SizedBox(width: 12),
              if (due != null) ...[
                Icon(
                  overdue
                      ? Icons.warning_amber_outlined
                      : Icons.event_outlined,
                  size: 13,
                  color: overdue
                      ? AmosColors.error
                      : AmosColors.textMuted,
                ),
                const SizedBox(width: 5),
                Text(
                  Fmt.jalali(due),
                  style: AmosType.caption.copyWith(
                    color: overdue ? AmosColors.error : null,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
