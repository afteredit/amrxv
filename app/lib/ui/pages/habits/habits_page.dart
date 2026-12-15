import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../editors.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';

/// Habits & routines board — real check-ins, streaks and a 30-day strip.
///
/// Real check-ins, streaks and a 30-day heat strip.
class HabitsPage extends StatelessWidget {
  const HabitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final habits = scope.data.habits;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child:
                    Text('روتین‌ها', style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              AmosButton(
                label: 'عادت جدید',
                icon: Icons.add,
                onPressed: () => openHabitEditor(context),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.sm),
          if (habits.isEmpty)
            EmptyState(
              icon: Icons.repeat_outlined,
              title: 'عادتی ثبت نشده',
              message:
                  'عادت‌های روزانه، هفتگی یا ماهانه خود را اضافه کنید و با '
                  'هر تیک روزانه، رکورد پیوستهٔ خود را بسازید.',
              actionLabel: 'عادت جدید',
              onAction: () => openHabitEditor(context),
            )
          else
            for (final h in habits) ...[
              _HabitCard(
                habit: h,
                days: scope.data.habitCheckins[h.id] ?? const <String>{},
              ),
              const SizedBox(height: AmosSpacing.sm),
            ],
          if (habits.isNotEmpty) ...[
            const SizedBox(height: AmosSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AmosSpacing.lg),
              decoration: AmosGlass.box(sheen: true),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_outline,
                          size: 15, color: AmosColors.primary),
                      const SizedBox(width: 7),
                      Text('قانون رکورد', style: AmosType.h3),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'یک روز جاافتادن رکورد را می‌شکند، اما تیک زدن امروز '
                    'همیشه از همان‌جا ادامه می‌دهد. بهترین رکوردتان هرگز '
                    'از دست نمی‌رود.',
                    style: AmosType.bodySmall,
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

class _HabitCard extends StatelessWidget {
  const _HabitCard({required this.habit, required this.days});

  final Habit habit;
  final Set<String> days;

  static String _freqFa(String v) => switch (v) {
        'weekly' => 'هفتگی',
        'monthly' => 'ماهانه',
        _ => 'روزانه',
      };

  @override
  Widget build(BuildContext context) {
    final today = _key(DateTime.now());
    final doneToday = days.contains(today);
    final scope = AppScope.of(context);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(habit.name, style: AmosType.h3),
              ),
              StatusPill(_freqFa(habit.frequency)),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(AmosRadius.pill),
                onTap: () => scope.data.toggleHabit(habit),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: doneToday
                        ? AmosColors.primary
                        : Colors.transparent,
                    border: Border.all(
                      color: doneToday
                          ? AmosColors.primary
                          : AmosColors.borderStrong,
                      width: 1.4,
                    ),
                  ),
                  child: Icon(
                    doneToday ? Icons.check : Icons.add,
                    size: 20,
                    color: doneToday
                        ? Colors.white
                        : AmosColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.local_fire_department_outlined,
                  size: 15,
                  color: habit.streak > 0
                      ? AmosColors.primary
                      : AmosColors.textMuted),
              const SizedBox(width: 5),
              Text('${Fmt.toFa(habit.streak)} روز رکورد',
                  style: AmosType.bodySmall),
              const SizedBox(width: 14),
              Icon(Icons.emoji_events_outlined,
                  size: 15, color: AmosColors.textMuted),
              const SizedBox(width: 5),
              Text('بهترین: ${Fmt.toFa(habit.bestStreak)}',
                  style: AmosType.caption),
              const Spacer(),
              Text(
                doneToday ? 'امروز انجام شد' : 'امروز: —',
                style: AmosType.caption.copyWith(
                  color: doneToday ? AmosColors.success : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Strip(days: days),
        ],
      ),
    );
  }

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// Last 30 days as a heat strip — filled dots are check-ins.
class _Strip extends StatelessWidget {
  const _Strip({required this.days});

  final Set<String> days;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cells = <(String, bool)>[];
    for (var i = 29; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      cells.add((_key(d), days.contains(_key(d))));
    }

    return LayoutBuilder(
      builder: (context, c) {
        const gap = 4.0;
        final size = (c.maxWidth - gap * 29) / 30;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final (day, on) in cells)
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: on
                      ? AmosColors.primary
                      : AmosColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(size / 2),
                  border: Border.all(
                    color: on
                        ? AmosColors.primary
                        : AmosColors.border,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
