import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../state/app_scope.dart';
import '../editors.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';

/// The assistant — real analysis over local data, no cloud, no API key.
///
/// Everything here is computed from what is already in SQLite: today's plan,
/// what is overdue, how the week went, what the notes say, what the budget
/// should look like, and where progress has stalled. It never invents data.
class AssistantPage extends StatelessWidget {
  const AssistantPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final data = scope.data;
    final repos = scope.repos;
    final now = DateTime.now();
    final today = _key(now);
    final weekAgo = now.subtract(const Duration(days: 7));

    // ---- today
    final dueToday = data.tasks
        .where((t) => t.dueDate == today && t.status != 'done')
        .toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));
    final eventsToday = data.events.where((e) {
      final s = DateTime.tryParse(e.startAt);
      return s != null && _key(s) == today;
    }).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));

    // ---- overdue
    final overdue = data.tasks
        .where((t) =>
            t.dueDate != null &&
            t.status != 'done' &&
            DateTime.tryParse(t.dueDate!)!.isBefore(DateTime(now.year, now.month, now.day)))
        .toList()
      ..sort((a, b) {
        final d = (a.dueDate ?? '').compareTo(b.dueDate ?? '');
        return d != 0 ? d : b.priority.compareTo(a.priority);
      });

    // ---- week
    final weekDone = data.tasks
        .where((t) =>
            t.status == 'done' &&
            t.completedAt != null &&
            DateTime.tryParse(t.completedAt!)!.isAfter(weekAgo))
        .length;
    final weekTotal = data.tasks.where((t) {
      final c = t.createdAt;
      return DateTime.tryParse(c)!.isAfter(weekAgo);
    }).length;
    final weekRate = weekTotal == 0 ? null : weekDone / weekTotal;

    // ---- notes digest
    final recentNotes = data.notes.take(4).toList();

    // ---- budget suggestion from the last three months
    final threeMonthsAgo = DateTime(now.year, now.month - 3, now.day);
    final tx = repos.transactions(
      from: Fmt.isoDate(threeMonthsAgo),
      to: Fmt.isoDate(now),
    );
    final income =
        tx.where((t) => t.type == 'income').fold<double>(0, (s, t) => s + t.amount);
    final expense =
        tx.where((t) => t.type == 'expense').fold<double>(0, (s, t) => s + t.amount);
    final months = now.month >= 3 ? 3.0 : now.month.toDouble();
    final avgIncome = income / months;
    final avgExpense = expense / months;
    final suggestedBudget = avgIncome > 0 ? avgIncome * 0.75 : 0.0;

    // ---- stalled progress
    final stalled = <String>[];
    for (final p in data.projects) {
      if (p.status == 'active' && p.progress < 25) {
        stalled.add('پروژه «${p.name}» با ${Fmt.toFa(p.progress)}٪ پیشرفت');
      }
    }
    for (final g in data.goals) {
      if (g.status == 'active' && g.progress < 20) {
        stalled.add('هدف «${g.title}» با ${Fmt.toFa(g.progress)}٪ پیشرفت');
      }
    }

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_outlined,
                  size: 18, color: AmosColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text('دستیار هوشمند',
                    style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              StatusPill('آنلاین نیست · محلی', color: AmosColors.success),
            ],
          ),
          const SizedBox(height: AmosSpacing.sm),
          Text(
            'همهٔ این تحلیل‌ها روی دادهٔ همین دستگاه ساخته می‌شوند؛ '
            'چیزی به بیرون فرستاده نمی‌شود.',
            style: AmosType.caption,
          ),
          const SizedBox(height: AmosSpacing.lg),

          _Card(
            title: 'برنامهٔ امروز',
            icon: Icons.today_outlined,
            child: dueToday.isEmpty && eventsToday.isEmpty
                ? Text('امروز کاری با مهلت امروز ندارید. می‌توانید '
                    'روی برنامهٔ هفته تمرکز کنید.', style: AmosType.bodySmall)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final t in dueToday.take(6))
                        _Line(
                          icon: Icons.flag_outlined,
                          text: t.title,
                          trailing: _priorityFa(t.priority),
                          trailingColor: t.priority >= 2
                              ? AmosColors.primary
                              : AmosColors.textMuted,
                          onTap: () => openTaskEditor(context, task: t),
                        ),
                      for (final e in eventsToday.take(4))
                        _Line(
                          icon: Icons.event_outlined,
                          text: e.title,
                          trailing: Fmt.clock(DateTime.tryParse(e.startAt) ??
                              DateTime.now()),
                          onTap: () => openEventEditor(context, event: e),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: AmosSpacing.md),

          _Card(
            title: 'اولویت‌ها — کارهای عقب‌افتاده',
            icon: Icons.priority_high_outlined,
            trailing: overdue.isEmpty ? null : StatusPill('${Fmt.toFa(overdue.length)} مورد', color: AmosColors.error),
            child: overdue.isEmpty
                ? Text('هیچ کاری از موعدش عقب نیست. آفرین.',
                    style: AmosType.bodySmall)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final t in overdue.take(6))
                        _Line(
                          icon: Icons.error_outline,
                          text: t.title,
                          trailing: Fmt.jalali(
                              DateTime.tryParse(t.dueDate!) ?? DateTime.now()),
                          trailingColor: AmosColors.error,
                          onTap: () => openTaskEditor(context, task: t),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: AmosSpacing.md),

          _Card(
            title: 'جمع‌بندی هفته',
            icon: Icons.summarize_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatLine('کارهای ساخته‌شده', Fmt.toFa(weekTotal)),
                _StatLine('کارهای تمام‌شده', Fmt.toFa(weekDone)),
                _StatLine(
                  'نرخ تکمیل',
                  weekRate == null
                      ? '—'
                      : '${Fmt.toFa((weekRate * 100).round())}٪',
                ),
                _StatLine('پروژه‌های فعال',
                    Fmt.toFa(data.projects.where((p) => p.status == 'active').length)),
                _StatLine('اهداف فعال',
                    Fmt.toFa(data.goals.where((g) => g.status == 'active').length)),
              ],
            ),
          ),
          const SizedBox(height: AmosSpacing.md),

          _Card(
            title: 'خلاصهٔ یادداشت‌ها',
            icon: Icons.notes_outlined,
            child: recentNotes.isEmpty
                ? Text('هنوز یادداشتی ندارید.', style: AmosType.bodySmall)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final n in recentNotes)
                        _Line(
                          icon: Icons.description_outlined,
                          text: n.title,
                          trailing: Fmt.jalali(
                              DateTime.tryParse(n.createdAt) ?? DateTime.now()),
                          onTap: () => openNoteEditor(context, note: n),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: AmosSpacing.md),

          _Card(
            title: 'پیشنهاد بودجه',
            icon: Icons.account_balance_wallet_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (suggestedBudget == 0)
                  Text(
                    'برای پیشنهاد بودجه به سه ماه تراکنش نیاز داریم. '
                    'فعلاً درآمدی ثبت نشده است.',
                    style: AmosType.bodySmall,
                  )
                else ...[
                  _StatLine('میانگین درآمد ماهانه', Fmt.money(avgIncome)),
                  _StatLine('میانگین هزینه ماهانه', Fmt.money(avgExpense)),
                  _StatLine('سقف پیشنهادی هزینه', Fmt.money(suggestedBudget)),
                  const SizedBox(height: 8),
                  Text(
                    'سقف پیشنهادی ٪۷۵ درآمد است تا حداقل ٪۲۵ برای '
                    'پس‌انداز کنار بماند. این یک قاعدهٔ ساده است، '
                    'توصیهٔ مالی نیست.',
                    style: AmosType.caption,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AmosSpacing.md),

          _Card(
            title: 'هشدار افت پیشرفت',
            icon: Icons.trending_down_outlined,
            trailing:
                stalled.isEmpty ? StatusPill('خوب', color: AmosColors.success) : null,
            child: stalled.isEmpty
                ? Text('همهٔ پروژه‌ها و اهداف در مسیراند.',
                    style: AmosType.bodySmall)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final s in stalled.take(6))
                        _Line(
                          icon: Icons.remove_circle_outline,
                          text: s,
                          trailingColor: AmosColors.warning,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  static String _priorityFa(int p) => switch (p) {
        3 => 'بحرانی',
        2 => 'زیاد',
        1 => 'متوسط',
        _ => 'کم',
      };

  static String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AmosGlass.box(),
      padding: const EdgeInsets.all(AmosSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AmosColors.primary),
              const SizedBox(width: 7),
              Expanded(child: Text(title, style: AmosType.h3)),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.text,
    this.trailing,
    this.trailingColor,
    this.onTap,
  });

  final IconData icon;
  final String text;
  final String? trailing;
  final Color? trailingColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AmosRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 15, color: AmosColors.textMuted),
            const SizedBox(width: 9),
            Expanded(child: Text(text, style: AmosType.bodySmall)),
            if (trailing != null)
              Text(
                trailing!,
                style: AmosType.caption.copyWith(color: trailingColor),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AmosType.bodySmall),
          Text(value, style: AmosType.h3.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}
