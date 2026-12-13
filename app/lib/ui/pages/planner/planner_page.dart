import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';
import '../../widgets/rows.dart';
import '../editors.dart';

/// Daily Life hub: today's schedule, task list, routines (Phase 2 marked).
class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key});

  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  String _filter = 'all';
  String _search = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      if (_search != _searchCtrl.text) {
        setState(() => _search = _searchCtrl.text);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final today = Fmt.isoDate(now);

    final all = scope.data.tasks.where((t) {
      if (_search.trim().isEmpty) return true;
      final q = _search.trim().toLowerCase();
      return t.title.toLowerCase().contains(q) ||
          t.notes.toLowerCase().contains(q);
    }).toList();

    final filtered = all.where((t) {
      return switch (_filter) {
        'today' => t.dueDate == today || t.startDate == today,
        'overdue' => t.isOverdue,
        'open' => !t.isDone,
        'done' => t.isDone,
        _ => true,
      };
    }).toList();

    final todaysEvents = scope.repos
        .events(
          from: DateTime(now.year, now.month, now.day),
          to: DateTime(now.year, now.month, now.day, 23, 59),
        )
        .toList();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('زندگی روزانه',
                    style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              AmosButton(
                label: 'کار جدید',
                icon: Icons.add,
                onPressed: () => openTaskEditor(context),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.md),
          AmosSearchField(
            controller: _searchCtrl,
            hint: 'جستجو در کارها…',
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: AmosSpacing.md),
          ChipBar<String>(
            options: const ['all', 'today', 'open', 'overdue', 'done'],
            selected: _filter,
            onSelect: (v) => setState(() => _filter = v),
            labelOf: (v) => switch (v) {
              'all' => 'همه',
              'today' => 'امروز',
              'open' => 'باز',
              'overdue' => 'عقب‌افتاده',
              _ => 'انجام‌شده',
            },
          ),
          const SizedBox(height: AmosSpacing.lg),
          if (todaysEvents.isNotEmpty) ...[
            PanelCard(
              title: 'رویدادهای امروز',
              icon: Icons.event_outlined,
              child: Column(
                children: [
                  for (final e in todaysEvents)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Text(Fmt.clock(e.start),
                              style: AmosType.bodySmall.copyWith(
                                  color: AmosColors.primary,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(e.title,
                                style: AmosType.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          if (e.location.isNotEmpty)
                            Text(e.location, style: AmosType.caption),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AmosSpacing.lg),
          ],
          Row(
            children: [
              Text('کارها', style: AmosType.h3),
              const SizedBox(width: 8),
              StatusPill('${Fmt.toFa(filtered.length)} مورد'),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _openRoutines(context),
                icon: const Icon(Icons.repeat, size: 15),
                label: Text('روتین‌ها (فاز ۲)', style: AmosType.caption),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.sm),
          if (filtered.isEmpty)
            EmptyState(
              icon: Icons.checklist_outlined,
              title: 'کاری یافت نشد',
              message: _filter == 'all'
                  ? 'هنوز کاری ثبت نکرده‌اید. با «کار جدید» شروع کنید.'
                  : 'در این فیلتر موردی وجود ندارد.',
              actionLabel: 'کار جدید',
              onAction: () => openTaskEditor(context),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AmosColors.surface,
                borderRadius: BorderRadius.circular(AmosRadius.md),
                border: Border.all(color: AmosColors.border),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < filtered.length; i++) ...[
                    if (i > 0) const Divider(indent: 14, endIndent: 14),
                    _PlannerTile(task: filtered[i]),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _openRoutines(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('روتین‌ها و عادات', style: AmosType.h3),
        content: Text(
          'این بخش در فاز ۲ (مدیریت عادات و روتین‌ها) پیاده‌سازی می‌شود. '
          'در حال حاضر فقط کارهای تکراری (روزانه/هفتگی/ماهانه) در فهرست کارها '
          'با برچسب «تکراری» نمایش داده می‌شوند.',
          style: AmosType.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('متوجه شدم'),
          ),
        ],
      ),
    );
  }
}

class _PlannerTile extends StatelessWidget {
  const _PlannerTile({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);

    return InkWell(
      onTap: () => openTaskEditor(context, task: task),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Row(
          children: [
            InkWell(
              onTap: () {
                final next = Task(
                  id: task.id,
                  title: task.title,
                  notes: task.notes,
                  projectId: task.projectId,
                  category: task.category,
                  priority: task.priority,
                  status: task.isDone ? 'todo' : 'done',
                  startDate: task.startDate,
                  dueDate: task.dueDate,
                  scheduledTime: task.scheduledTime,
                  recurring: task.recurring,
                  parentId: task.parentId,
                  completedAt: task.isDone ? null : nowIso(),
                  createdAt: task.createdAt,
                  updatedAt: task.updatedAt,
                  version: task.version,
                  deleted: task.deleted,
                );
                scope.data.saveTask(next);
              },
              borderRadius: BorderRadius.circular(100),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  task.isDone
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: task.isDone
                      ? AmosColors.success
                      : (task.isOverdue
                          ? AmosColors.error
                          : AmosColors.textMuted),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 3,
              height: 30,
              decoration: BoxDecoration(
                color: priorityColor(task.priority),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: AmosType.body.copyWith(
                      fontSize: 13.5,
                      color: task.isDone
                          ? AmosColors.textMuted
                          : AmosColors.textPrimary,
                      decoration: task.isDone
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      if (task.dueDate != null)
                        Text(
                          'مهلت ${Fmt.relativeDay(task.dueDate!)}',
                          style: AmosType.caption.copyWith(
                            color: task.isOverdue && !task.isDone
                                ? AmosColors.error
                                : AmosColors.textMuted,
                          ),
                        ),
                      if (task.scheduledTime != null)
                        Text(task.scheduledTime!, style: AmosType.caption),
                      if (task.recurring != null)
                        const Text('تکراری', style: AmosType.caption),
                    ],
                  ),
                ],
              ),
            ),
            if (task.projectId != null)
              StatusPill(
                scope.repos.project(task.projectId!)?.name ?? '',
                color: AmosColors.info,
              ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_left,
                size: 18, color: AmosColors.textMuted),
          ],
        ),
      ),
    );
  }
}
