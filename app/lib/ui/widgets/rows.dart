import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import 'common.dart';
import '../../core/theme.dart';
import 'charts.dart';
import '../../data/models.dart';
import '../../state/app_scope.dart';

String priorityLabel(int p) => switch (p) {
      3 => 'فوری',
      2 => 'زیاد',
      1 => 'عادی',
      _ => 'کم',
    };

Color priorityColor(int p) => switch (p) {
      3 => AmosColors.error,
      2 => AmosColors.warning,
      1 => AmosColors.info,
      _ => AmosColors.textMuted,
    };

String statusLabel(String s) => switch (s) {
      'done' => 'انجام‌شده',
      'doing' => 'در حال انجام',
      _ => 'در انتظار',
    };

Color statusColor(String s) => switch (s) {
      'done' => AmosColors.success,
      'doing' => AmosColors.info,
      _ => AmosColors.textMuted,
    };

/// Compact task row used by dashboard panels and lists.
class TaskRow extends StatelessWidget {
  const TaskRow({super.key, required this.task, this.showProject = true});

  final Task task;
  final bool showProject;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);
    final projectName =
        showProject && task.projectId != null
            ? scope.repos.project(task.projectId!)?.name
            : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(
            task.isDone
                ? Icons.check_circle_outline
                : (task.isOverdue
                    ? Icons.error_outline
                    : Icons.radio_button_unchecked),
            size: 16,
            color: task.isDone
                ? AmosColors.success
                : (task.isOverdue ? AmosColors.error : AmosColors.textMuted),
          ),
          const SizedBox(width: 10),
          Container(
            width: 3,
            height: 22,
            decoration: BoxDecoration(
              color: priorityColor(task.priority),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: AmosType.bodySmall.copyWith(
                    color: task.isDone
                        ? AmosColors.textMuted
                        : AmosColors.textPrimary,
                    decoration:
                        task.isDone ? TextDecoration.lineThrough : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (task.dueDate != null || task.scheduledTime != null)
                  Text(
                    [
                      if (task.dueDate != null)
                        'مهلت ${Fmt.relativeDay(task.dueDate!)}',
                      if (task.scheduledTime != null) task.scheduledTime!,
                      if (projectName != null) projectName,
                    ].join(' · '),
                    style: AmosType.caption.copyWith(
                      color: task.isOverdue && !task.isDone
                          ? AmosColors.error
                          : AmosColors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Project row with progress bar.
class ProjectRow extends StatelessWidget {
  const ProjectRow({super.key, required this.project, this.onTap});

  final Project project;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(
        int.parse(project.color.replaceFirst('#', '0xFF'), radix: 16));
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AmosRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 30,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          project.name,
                          style: AmosType.bodySmall.copyWith(
                            color: AmosColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      StatusPill(projectStatusLabel(project.status)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ProgressBar(
                    project.progress / 100,
                    color: color,
                    height: 5,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 38,
              child: Text(
                '${Fmt.toFa(project.progress)}٪',
                style: AmosType.caption,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String projectStatusLabel(String s) => switch (s) {
      'active' => 'فعال',
      'paused' => 'متوقف',
      _ => 'تمام',
    };

/// Finance transaction row.
class TxRow extends StatelessWidget {
  const TxRow({super.key, required this.tx, this.onTap});

  final Transaction tx;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.isIncome;
    final color = isIncome ? AmosColors.success : AmosColors.error;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AmosRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withOpacity(.12),
                borderRadius: BorderRadius.circular(AmosRadius.sm),
                border: Border.all(color: color.withOpacity(.4)),
              ),
              child: Icon(
                isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                size: 15,
                color: color,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.description.isEmpty
                        ? Fmt.categoryFa(tx.category)
                        : tx.description,
                    style: AmosType.bodySmall.copyWith(
                      color: AmosColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${Fmt.categoryFa(tx.category)} · ${Fmt.jalali(DateTime.tryParse(tx.occurredAt) ?? DateTime.now())}',
                    style: AmosType.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${isIncome ? '+' : '−'}${Fmt.compact(tx.amount)}',
              style: AmosType.bodySmall.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
      ),
    );
  }
}
