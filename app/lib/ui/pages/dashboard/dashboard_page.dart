import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../finance/finance_page.dart';
import '../planner/planner_page.dart';
import '../reports/reports_page.dart';
import '../shell_helpers.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/rows.dart';
import '../editors.dart';

enum DashboardMode { command, focus, analytics }

/// Central dashboard with the three required modes.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.initialMode = DashboardMode.command});

  final DashboardMode initialMode;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late DashboardMode _mode = widget.initialMode;

  static const _modes = [
    (DashboardMode.command, 'فرمان', 'Command'),
    (DashboardMode.focus, 'تمرکز', 'Focus'),
    (DashboardMode.analytics, 'تحلیل', 'Analytics'),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: AmosColors.surface,
          padding: const EdgeInsets.symmetric(
              horizontal: AmosSpacing.lg, vertical: 10),
          child: Row(
            children: [
              for (final (m, fa, en) in _modes)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: InkWell(
                    onTap: () => setState(() => _mode = m),
                    borderRadius: BorderRadius.circular(AmosRadius.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: _mode == m
                            ? AmosColors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(AmosRadius.sm),
                        border: Border.all(
                          color: _mode == m
                              ? AmosColors.primary
                              : AmosColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            fa,
                            style: AmosType.caption.copyWith(
                              color: _mode == m
                                  ? Colors.white
                                  : AmosColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            en,
                            style: AmosType.caption.copyWith(
                              color: _mode == m
                                  ? Colors.white70
                                  : AmosColors.textMuted,
                              fontSize: 9.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              if (isWide) const _CommandClock(),
            ],
          ),
        ),
        Expanded(
          child: switch (_mode) {
            DashboardMode.command => const _CommandMode(),
            DashboardMode.focus => const _FocusMode(),
            DashboardMode.analytics => const AnalyticsMode(),
          },
        ),
      ],
    );
  }
}

class _CommandClock extends StatefulWidget {
  const _CommandClock();

  @override
  State<_CommandClock> createState() => _CommandClockState();
}

class _CommandClockState extends State<_CommandClock> {
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    Future.doWhile(() async {
      await Future<void>.delayed(const Duration(seconds: 10));
      if (!mounted) return false;
      setState(() => _now = DateTime.now());
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final j = Jalali.fromDateTime(_now);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(Fmt.clock(_now),
            style: AmosType.body.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        Text(
          '${j.day} ${Jalali.monthNamesFa[j.month - 1]} ${Fmt.toFa(j.year)}',
          style: AmosType.caption,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- COMMAND

class _CommandMode extends StatelessWidget {
  const _CommandMode();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final today = Fmt.isoDate(now);
    final stats = scope.data.stats;
    final month = today.substring(0, 7);

    final tasksToday = scope.repos.tasksByDate(today);
    final openTasks =
        scope.data.tasks.where((t) => !t.isDone).take(6).toList();
    final activeProjects =
        scope.data.projects.where((p) => p.status == 'active').toList();
    final recentTx = scope.data.transactions.take(5).toList();
    final upcoming = scope.data.events
        .where((e) => !e.deleted && e.start.isAfter(now))
        .take(4)
        .toList();

    final income = (stats['monthIncome'] ?? 0).toDouble();
    final expense = (stats['monthExpense'] ?? 0).toDouble();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Banner(),
          const SizedBox(height: AmosSpacing.lg),
          if (isCompact(context))
            Column(
              children: [
                _metricGrid(context, stats, income, expense),
                const SizedBox(height: AmosSpacing.lg),
                _todayPanel(tasksToday, context),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: _metricGrid(context, stats, income, expense)),
                const SizedBox(width: AmosSpacing.lg),
                Expanded(flex: 2, child: _todayPanel(tasksToday, context)),
              ],
            ),
          const SizedBox(height: AmosSpacing.lg),
          if (isCompact(context))
            Column(
              children: [
                _projectPanel(activeProjects, context),
                const SizedBox(height: AmosSpacing.lg),
                _financePanel(recentTx, context),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    flex: 3,
                    child: _projectPanel(activeProjects, context)),
                const SizedBox(width: AmosSpacing.lg),
                Expanded(
                    flex: 2,
                    child: _financePanel(recentTx, context)),
              ],
            ),
          const SizedBox(height: AmosSpacing.lg),
          _agendaPanel(upcoming, openTasks, context),
        ],
      ),
    );
  }

  Widget _metricGrid(BuildContext context, Map<String, int> stats,
      double income, double expense) {
    return GridView.count(
      crossAxisCount: isCompact(context) ? 2 : 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AmosSpacing.md,
      crossAxisSpacing: AmosSpacing.md,
      childAspectRatio: isCompact(context) ? 1.7 : 1.85,
      children: [
        MetricCard(
          label: 'کارهای امروز',
          value: Fmt.toFa(stats['tasksToday'] ?? 0),
          icon: Icons.checklist_outlined,
          caption: 'مهلت امروز',
        ),
        MetricCard(
          label: 'کارهای باز',
          value: Fmt.toFa(stats['openTasks'] ?? 0),
          icon: Icons.pending_actions_outlined,
          caption: 'در انتظار انجام',
          accent: AmosColors.warning,
        ),
        MetricCard(
          label: 'پروژه‌های فعال',
          value: Fmt.toFa(stats['projectsActive'] ?? 0),
          icon: Icons.workspaces_outline,
          caption: 'در حال اجرا',
          accent: AmosColors.info,
        ),
        MetricCard(
          label: 'خالص این ماه',
          value: Fmt.compact(income - expense),
          icon: Icons.account_balance_wallet_outlined,
          caption: 'درآمد ${Fmt.compact(income)} / هزینه ${Fmt.compact(expense)}',
          accent: (income - expense) >= 0 ? AmosColors.success : AmosColors.error,
        ),
      ],
    );
  }

  Widget _todayPanel(List<Task> tasksToday, BuildContext context) {
    return PanelCard(
      title: 'برنامه امروز',
      icon: Icons.today_outlined,
      trailing: TextButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const PlannerPage()),
        ),
        child: const Text('همه'),
      ),
      child: tasksToday.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text('امروز کاری ثبت نشده است', style: AmosType.bodySmall),
            )
          : Column(
              children: [
                for (final t in tasksToday.take(6)) TaskRow(task: t),
              ],
            ),
    );
  }

  Widget _projectPanel(List<Project> projects, BuildContext context) {
    return PanelCard(
      title: 'پروژه‌ها',
      icon: Icons.workspaces_outlined,
      trailing: Text(
        '${Fmt.toFa(projects.length)} فعال',
        style: AmosType.caption,
      ),
      child: projects.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child:
                  Text('پروژه فعالی وجود ندارد', style: AmosType.bodySmall),
            )
          : Column(
              children: [
                for (final p in projects.take(5)) ProjectRow(project: p),
              ],
            ),
    );
  }

  Widget _financePanel(List<Transaction> tx, BuildContext context) {
    return PanelCard(
      title: 'آخرین تراکنش‌ها',
      icon: Icons.receipt_long_outlined,
      trailing: TextButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const FinancePage()),
        ),
        child: const Text('مالی'),
      ),
      child: tx.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text('تراکنشی ثبت نشده است', style: AmosType.bodySmall),
            )
          : Column(
              children: [for (final t in tx.take(5)) TxRow(tx: t)],
            ),
    );
  }

  Widget _agendaPanel(
      List<CalEvent> upcoming, List<Task> openTasks, BuildContext context) {
    return PanelCard(
      title: 'دستور کار',
      icon: Icons.rule_outlined,
      child: isCompact(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _agendaList(upcoming, openTasks),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _agendaList(upcoming, openTasks)),
              ],
            ),
    );
  }

  Widget _agendaList(List<CalEvent> upcoming, List<Task> openTasks) {
    if (upcoming.isEmpty && openTasks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text('موردی برای نمایش نیست', style: AmosType.bodySmall),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in upcoming)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AmosColors.info,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.title,
                          style: AmosType.bodySmall.copyWith(
                              color: AmosColors.textPrimary)),
                      Text(
                        '${Fmt.dayName(e.start)} ${Fmt.jalali(e.start)} · ${Fmt.clock(e.start)}'
                        '${e.location.isEmpty ? '' : ' · ${e.location}'}',
                        style: AmosType.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (openTasks.isNotEmpty) ...[
          const Divider(height: 18),
          for (final t in openTasks.take(4)) TaskRow(task: t),
        ],
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12
        ? 'صبح بخیر'
        : (hour < 18 ? 'عصر بخیر' : 'شب بخیر');
    final user = scope.auth.session?.username ?? '';
    final j = Jalali.fromDateTime(now);

    return Container(
      padding: const EdgeInsets.all(AmosSpacing.lg),
      decoration: BoxDecoration(
        color: AmosColors.surface,
        borderRadius: BorderRadius.circular(AmosRadius.md),
        border: const Border(
          top: BorderSide(color: AmosColors.border),
          bottom: BorderSide(color: AmosColors.border),
          left: BorderSide(color: AmosColors.border),
          right: BorderSide(color: AmosColors.primary, width: 3),
        ),
      ),
      child: isCompact(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bannerText(context, greeting, user, j, now),
              ],
            )
          : Row(
              children: [
                Expanded(
                    child: _bannerText(context, greeting, user, j, now)),
                const _WeatherSlot(),
              ],
            ),
    );
  }

  Widget _bannerText(BuildContext context, String greeting, String user,
      Jalali j, DateTime now) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          user.isEmpty ? greeting : '$greeting، ${user.isEmpty ? '' : user}',
          style: AmosType.h1.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 4),
        Text(
          '${Jalali.weekdayNamesFa[(now.weekday + 1) % 7]}، '
          '${j.day} ${Jalali.monthNamesFa[j.month - 1]} ${Fmt.toFa(j.year)} '
          '· ${Fmt.gregorian(now)}',
          style: AmosType.bodySmall,
        ),
        if (isCompact(context)) ...[
          const SizedBox(height: 10),
          const _WeatherSlot(),
        ],
      ],
    );
  }
}

/// Weather slot — honest state: no API key is bundled with the app, so it
/// shows an explicit "needs connection" message instead of fake data.
class _WeatherSlot extends StatelessWidget {
  const _WeatherSlot();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AmosColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AmosRadius.sm),
        border: Border.all(color: AmosColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_outlined,
              size: 17, color: AmosColors.textMuted),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('آب‌وهوا', style: AmosType.caption),
              Text(
                'غیرفعال — نیازمند کلید API',
                style: AmosType.caption.copyWith(
                  color: AmosColors.warning,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ FOCUS

class _FocusMode extends StatefulWidget {
  const _FocusMode();

  @override
  State<_FocusMode> createState() => _FocusModeState();
}

class _FocusModeState extends State<_FocusMode> {
  Task? _selected;
  bool _showCompleted = false;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final tasks = scope.data.tasks.where((t) {
      if (_showCompleted) return true;
      return !t.isDone;
    }).toList();

    final now = DateTime.now();
    final today = scope.data.tasks
        .where((t) => t.dueDate == Fmt.isoDate(now))
        .toList();
    final overdue =
        scope.data.tasks.where((t) => t.isOverdue).toList();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('کارها', style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              AmosButton(
                label: 'کار جدید',
                icon: Icons.add,
                onPressed: () => _newTask(context),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.md),
          Row(
            children: [
              StatusPill('امروز: ${Fmt.toFa(today.length)}',
                  color: AmosColors.info, filled: true),
              const SizedBox(width: 7),
              if (overdue.isNotEmpty)
                StatusPill('عقب‌افتاده: ${Fmt.toFa(overdue.length)}',
                    color: AmosColors.error, filled: true),
              const Spacer(),
              TextButton.icon(
                onPressed: () => setState(() => _showCompleted = !_showCompleted),
                icon: Icon(
                  _showCompleted ? Icons.visibility_off : Icons.visibility,
                  size: 15,
                ),
                label: Text(
                  _showCompleted ? 'پنهان‌سازی انجام‌شده‌ها' : 'نمایش انجام‌شده‌ها',
                  style: AmosType.caption,
                ),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.sm),
          if (tasks.isEmpty)
            EmptyState(
              icon: Icons.check_circle_outline,
              title: 'کاری در فهرست نیست',
              message: 'با دکمه «کار جدید» اولین کار خود را ثبت کنید.',
              actionLabel: 'کار جدید',
              onAction: () => _newTask(context),
            )
          else
            Container(
              decoration: AmosGlass.box(radius: AmosRadius.md),
              child: Column(
                children: [
                  for (var i = 0; i < tasks.length; i++) ...[
                    if (i > 0) const Divider(indent: 14, endIndent: 14),
                    _FocusTaskTile(
                      task: tasks[i],
                      selected: _selected?.id == tasks[i].id,
                      onToggle: () => _toggle(tasks[i]),
                      onTap: () =>
                          setState(() => _selected = tasks[i]),
                    ),
                  ],
                ],
              ),
            ),
          if (_selected != null) ...[
            const SizedBox(height: AmosSpacing.lg),
            _TaskDetail(task: _selected!),
          ],
        ],
      ),
    );
  }

  void _toggle(Task t) {
    final scope = AppScope.read(context);
    final next = Task(
      id: t.id,
      title: t.title,
      notes: t.notes,
      projectId: t.projectId,
      category: t.category,
      priority: t.priority,
      status: t.isDone ? 'todo' : 'done',
      startDate: t.startDate,
      dueDate: t.dueDate,
      scheduledTime: t.scheduledTime,
      recurring: t.recurring,
      parentId: t.parentId,
      completedAt: t.isDone ? null : nowIso(),
      createdAt: t.createdAt,
      updatedAt: t.updatedAt,
      version: t.version,
      deleted: t.deleted,
    );
    scope.data.saveTask(next);
  }

  void _newTask(BuildContext context) => openTaskEditor(context);
}

class _FocusTaskTile extends StatelessWidget {
  const _FocusTaskTile({
    required this.task,
    required this.selected,
    required this.onToggle,
    required this.onTap,
  });

  final Task task;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final priorityColor = switch (task.priority) {
      3 => AmosColors.error,
      2 => AmosColors.warning,
      1 => AmosColors.info,
      _ => AmosColors.textMuted,
    };

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        color: selected ? AmosColors.primarySoft : Colors.transparent,
        child: Row(
          children: [
            InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(100),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  task.isDone
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 19,
                  color: task.isDone
                      ? AmosColors.success
                      : AmosColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Container(
              width: 3,
              height: 26,
              decoration: BoxDecoration(
                color: priorityColor,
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
                      color: task.isDone
                          ? AmosColors.textMuted
                          : AmosColors.textPrimary,
                      decoration:
                          task.isDone ? TextDecoration.lineThrough : null,
                      fontSize: 13.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (task.dueDate != null || task.projectId != null)
                    Text(
                      [
                        if (task.dueDate != null)
                          'مهلت ${Fmt.relativeDay(task.dueDate!)}',
                        if (task.scheduledTime != null) task.scheduledTime!,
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
            if (!task.isDone)
              const Icon(Icons.chevron_left,
                  size: 18, color: AmosColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _TaskDetail extends StatelessWidget {
  const _TaskDetail({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final projectName = task.projectId == null
        ? null
        : scope.repos.project(task.projectId!)?.name;

    return Container(
      decoration: BoxDecoration(
        color: AmosColors.surface,
        borderRadius: BorderRadius.circular(AmosRadius.md),
        border: Border.all(color: AmosColors.borderStrong),
      ),
      padding: const EdgeInsets.all(AmosSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(task.title, style: AmosType.h3),
              ),
              IconButton(
                tooltip: 'ویرایش',
                onPressed: () => openTaskEditor(context, task: task),
                icon: const Icon(Icons.edit_outlined, size: 18),
              ),
              IconButton(
                tooltip: 'حذف',
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف کار',
                    message: '«${task.title}» حذف شود؟ این عمل از سرور هم همگام می‌شود.',
                  );
                  if (ok && context.mounted) {
                    scope.data.removeTask(task);
                    showAmosSnack(context, 'کار حذف شد');
                  }
                },
                icon: const Icon(Icons.delete_outline,
                    size: 18, color: AmosColors.error),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.sm),
          if (task.notes.isNotEmpty)
            Text(task.notes, style: AmosType.bodySmall),
          const SizedBox(height: AmosSpacing.md),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              StatusPill(priorityLabel(task.priority),
                  color: priorityColor(task.priority), filled: true),
              StatusPill(statusLabel(task.status)),
              if (task.dueDate != null)
                StatusPill('مهلت ${Fmt.relativeDay(task.dueDate!)}'),
              if (task.scheduledTime != null) StatusPill(task.scheduledTime!),
              if (projectName != null)
                StatusPill(projectName, color: AmosColors.info),
              if (task.recurring != null) StatusPill('تکراری'),
            ],
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------- ANALYTICS

class AnalyticsMode extends StatelessWidget {
  const AnalyticsMode({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();

    // Last 6 months of expense/income.
    final months = <BarDatum>[];
    final incomeMonths = <BarDatum>[];
    for (var i = 5; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      final from = Fmt.isoDate(m);
      final to = Fmt.isoDate(DateTime(m.year, m.month + 1, 0));
      final t = scope.repos.totals(from: from, to: to);
      months.add(BarDatum(
        label: Jalali.monthNamesShort[Jalali.fromDateTime(m).month - 1],
        value: t.expense,
      ));
      incomeMonths.add(BarDatum(
        label: Jalali.monthNamesShort[Jalali.fromDateTime(m).month - 1],
        value: t.income,
      ));
    }

    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0);
    final byCategory = scope.repos.expenseByCategory(
      from: Fmt.isoDate(monthStart),
      to: Fmt.isoDate(monthEnd),
    );
    final totalCat =
        byCategory.fold<double>(0, (s, e) => s + e.amount);

    final taskTotal = scope.data.tasks.length;
    final taskDone =
        scope.data.tasks.where((t) => t.isDone).length;
    final taskRate = taskTotal == 0 ? 0.0 : taskDone / taskTotal;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('تحلیل', style: AmosType.h1.copyWith(fontSize: 20)),
          const SizedBox(height: AmosSpacing.lg),
          GridView.count(
            crossAxisCount: isCompact(context) ? 2 : 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AmosSpacing.md,
            crossAxisSpacing: AmosSpacing.md,
            childAspectRatio: isCompact(context) ? 1.7 : 1.9,
            children: [
              MetricCard(
                label: 'نرخ انجام کارها',
                value: '${Fmt.toFa((taskRate * 100).round())}٪',
                icon: Icons.donut_small_outlined,
                caption: '${Fmt.toFa(taskDone)} از ${Fmt.toFa(taskTotal)}',
                accent: taskRate >= .7
                    ? AmosColors.success
                    : (taskRate >= .4 ? AmosColors.warning : AmosColors.error),
              ),
              MetricCard(
                label: 'هزینه این ماه',
                value: Fmt.compact(
                    scope.repos.totals(from: Fmt.isoDate(monthStart), to: Fmt.isoDate(monthEnd)).expense),
                icon: Icons.trending_down,
                caption: 'ماه جاری',
                accent: AmosColors.error,
              ),
              MetricCard(
                label: 'درآمد این ماه',
                value: Fmt.compact(
                    scope.repos.totals(from: Fmt.isoDate(monthStart), to: Fmt.isoDate(monthEnd)).income),
                icon: Icons.trending_up,
                caption: 'ماه جاری',
                accent: AmosColors.success,
              ),
              MetricCard(
                label: 'یادداشت‌ها',
                value: Fmt.toFa(scope.data.notes.length),
                icon: Icons.notes_outlined,
                caption: 'در دانش',
                accent: AmosColors.info,
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.lg),
          if (isCompact(context))
            Column(
              children: [
                _expenseChart(months),
                const SizedBox(height: AmosSpacing.lg),
                _incomeChart(incomeMonths),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _expenseChart(months)),
                const SizedBox(width: AmosSpacing.lg),
                Expanded(child: _incomeChart(incomeMonths)),
              ],
            ),
          const SizedBox(height: AmosSpacing.lg),
          if (isCompact(context))
            Column(
              children: [
                _categoryPanel(byCategory, totalCat),
                const SizedBox(height: AmosSpacing.lg),
                _taskPanel(context, taskRate, taskDone, taskTotal),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: _categoryPanel(byCategory, totalCat)),
                const SizedBox(width: AmosSpacing.lg),
                Expanded(flex: 2, child: _taskPanel(context, taskRate, taskDone, taskTotal)),
              ],
            ),
          const SizedBox(height: AmosSpacing.lg),
          const _SpecialisedReports(),
          const SizedBox(height: AmosSpacing.lg),
          ReportsPage(compact: true),
        ],
      ),
    );
  }

  Widget _expenseChart(List<BarDatum> data) {
    return PanelCard(
      title: 'هزینه ۶ ماه اخیر',
      icon: Icons.bar_chart_outlined,
      child: BarChart(
        data: data,
        formatValue: Fmt.compact,
      ),
    );
  }

  Widget _incomeChart(List<BarDatum> data) {
    return PanelCard(
      title: 'درآمد ۶ ماه اخیر',
      icon: Icons.bar_chart_outlined,
      child: BarChart(
        data: data,
        formatValue: Fmt.compact,
        // ignore: avoid_redundant_argument_values
      ),
    );
  }

  Widget _categoryPanel(
      List<({String category, double amount})> byCategory, double total) {
    final segments = <({String label, double value, Color color})>[];
    for (var i = 0; i < byCategory.length && i < 5; i++) {
      segments.add((
        label: Fmt.categoryFa(byCategory[i].category),
        value: byCategory[i].amount,
        color: AmosColors.chartSeries[i % AmosColors.chartSeries.length],
      ));
    }

    return PanelCard(
      title: 'هزینه بر اساس دسته (این ماه)',
      icon: Icons.pie_chart_outline,
      child: byCategory.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text('در این ماه هزینه‌ای ثبت نشده',
                  style: AmosType.bodySmall),
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DonutChart(
                  segments: segments,
                  centerValue: Fmt.compact(total),
                  centerLabel: 'کل',
                ),
                const SizedBox(width: AmosSpacing.lg),
                Expanded(
                  child: ChartLegend([
                    for (final s in segments)
                      (
                        label: s.label,
                        color: s.color,
                        value: Fmt.compact(s.value),
                      ),
                  ]),
                ),
              ],
            ),
    );
  }

  Widget _taskPanel(BuildContext context, double rate, int done, int total) {
    return PanelCard(
      title: 'عملکرد کارها',
      icon: Icons.track_changes_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('نرخ انجام', style: AmosType.bodySmall),
              Text('${Fmt.toFa((rate * 100).round())}٪',
                  style: AmosType.h3.copyWith(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 8),
          ProgressBar(rate, color: rate >= .7 ? AmosColors.success : AmosColors.primary),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('انجام‌شده', style: AmosType.caption),
              Text(Fmt.toFa(done), style: AmosType.bodySmall),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('کل', style: AmosType.caption),
              Text(Fmt.toFa(total), style: AmosType.bodySmall),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(builder: (_) => const ReportsPage()),
            ),
            icon: const Icon(Icons.visibility_outlined, size: 15),
            label: const Text('گزارش جامع'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AmosColors.textSecondary,
              side: const BorderSide(color: AmosColors.borderStrong),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cash flow and savings rate for the current month, computed live.
class _SpecialisedReports extends StatelessWidget {
  const _SpecialisedReports();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final t = scope.repos.totals(
      from: Fmt.isoDate(DateTime(now.year, now.month, 1)),
      to: Fmt.isoDate(DateTime(now.year, now.month + 1, 0)),
    );
    final rate = t.income == 0
        ? null
        : ((t.income - t.expense) / t.income) * 100;

    return PanelCard(
      title: 'گزارش‌های تخصصی — این ماه',
      icon: Icons.insights_outlined,
      trailing: Text('واقعی', style: AmosType.caption),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _Stat('درآمد', Fmt.compact(t.income),
                    color: AmosColors.success),
              ),
              Expanded(
                child: _Stat('هزینه', Fmt.compact(t.expense),
                    color: AmosColors.error),
              ),
              Expanded(
                child: _Stat(
                  'خالص',
                  Fmt.compact(t.income - t.expense),
                  color: (t.income - t.expense) >= 0
                      ? AmosColors.primary
                      : AmosColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text('نرخ پس‌انداز', style: AmosType.bodySmall),
              ),
              Text(
                rate == null
                    ? 'درآمدی ثبت نشده'
                    : '${Fmt.toFa(rate.toStringAsFixed(1))}٪',
                style: AmosType.h3.copyWith(
                  fontSize: 14,
                  color: rate != null && rate >= 20
                      ? AmosColors.success
                      : AmosColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AmosType.caption),
        const SizedBox(height: 3),
        Text(value,
            style: AmosType.h3.copyWith(fontSize: 16, color: color)),
      ],
    );
  }
}
