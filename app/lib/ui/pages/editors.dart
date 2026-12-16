import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/theme_style.dart';
import '../../data/models.dart';
import '../../state/app_scope.dart';
import '../widgets/common.dart';
import '../widgets/rows.dart';

/// Editor entry points shared by every screen. Each opens a full-screen
/// form, validates the input and persists through [DataStore] (SQLite +
/// sync queue).

Future<void> openTaskEditor(BuildContext context, {Task? task}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _TaskEditor(task: task),
    ),
  );
}

Future<void> openEventEditor(BuildContext context, {CalEvent? event}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _EventEditor(event: event),
    ),
  );
}

Future<void> openTransactionEditor(BuildContext context,
    {Transaction? tx}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _TxEditor(tx: tx),
    ),
  );
}

Future<void> openNoteEditor(BuildContext context, {Note? note}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _NoteEditor(note: note),
    ),
  );
}

Future<void> openProjectEditor(BuildContext context, {Project? project}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _ProjectEditor(project: project),
    ),
  );
}

Future<void> openGoalEditor(BuildContext context, {Goal? goal}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _GoalEditor(goal: goal),
    ),
  );
}

Future<void> openHabitEditor(BuildContext context, {Habit? habit}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _HabitEditor(habit: habit),
    ),
  );
}

Future<void> openHealthEditor(BuildContext context, {HealthLog? log}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _HealthEditor(log: log),
    ),
  );
}

Future<void> openContactEditor(BuildContext context, {Contact? contact}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _ContactEditor(contact: contact),
    ),
  );
}

// ------------------------------------------------------------- helpers

class _FormScaffold extends StatelessWidget {
  const _FormScaffold({
    required this.title,
    required this.child,
    this.onSave,
    this.saveLabel = 'ذخیره',
    this.floatingActionButton,
  });

  final String title;
  final Widget child;
  final VoidCallback? onSave;
  final String saveLabel;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      appBar: AppBar(
        title: Text(title, style: AmosType.h3.copyWith(fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.close, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (onSave != null)
            TextButton(
              onPressed: onSave,
              child: Text(saveLabel,
                  style: AmosType.button.copyWith(color: AmosColors.primary)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AmosSpacing.lg),
          child: child,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.required = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AmosSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(label, style: AmosType.caption),
              if (required)
                const Text(' *',
                    style:
                        TextStyle(color: AmosColors.primary, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            validator: validator,
            onChanged: onChanged,
            style: AmosType.body,
            decoration: InputDecoration(hintText: hint),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.allowClear = true,
  });

  final String? label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool allowClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AmosSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null) ...[
            Text(label!, style: AmosType.caption),
            const SizedBox(height: 6),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final current = value == null
                        ? DateTime.now()
                        : (DateTime.tryParse(value!) ?? DateTime.now());
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: current,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      onChanged(
                          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 15),
                  label: Text(
                    value == null
                        ? 'انتخاب تاریخ'
                        : Fmt.jalali(DateTime.tryParse(value!) ??
                            DateTime.now()),
                    style: AmosType.bodySmall,
                  ),
                  style: OutlinedButton.styleFrom(
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                ),
              ),
              if (allowClear && value != null)
                IconButton(
                  tooltip: 'حذف تاریخ',
                  onPressed: () => onChanged(null),
                  icon: const Icon(Icons.clear, size: 16),
                  color: AmosColors.textMuted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.labelOf,
  });

  final String label;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T) labelOf;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AmosSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AmosType.caption),
          const SizedBox(height: 6),
          DropdownButtonFormField<T>(
            value: value,
            items: [
              for (final it in items)
                DropdownMenuItem<T>(
                  value: it,
                  child: Text(labelOf(it), style: AmosType.body),
                ),
            ],
            onChanged: onChanged,
            style: AmosType.body,
            decoration: const InputDecoration(),
            dropdownColor: AmosColors.surfaceRaised,
            iconEnabledColor: AmosColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- Task

class _TaskEditor extends StatefulWidget {
  const _TaskEditor({this.task});
  final Task? task;

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title ?? '');
  late final _notes = TextEditingController(text: widget.task?.notes ?? '');
  late String? _project = widget.task?.projectId;
  late String _status = widget.task?.status ?? 'todo';
  late int _priority = widget.task?.priority ?? 1;
  late String _category = widget.task?.category ?? 'personal';
  late String? _due = widget.task?.dueDate;
  late String? _start = widget.task?.startDate;
  late String? _time = widget.task?.scheduledTime;
  late String? _recurring = widget.task?.recurring;
  bool _saving = false;

  static const _categories = [
    'personal',
    'business',
    'health',
    'finance',
    'learning',
    'life',
  ];

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final t = widget.task;
    final now = nowIso();
    final next = Task(
      id: t?.id ?? newId(),
      title: _title.text.trim(),
      notes: _notes.text.trim(),
      projectId: _project,
      category: _category,
      priority: _priority,
      status: _status,
      startDate: _start,
      dueDate: _due,
      scheduledTime: _time,
      recurring: _recurring,
      parentId: t?.parentId,
      completedAt: _status == 'done'
          ? (t?.completedAt ?? now)
          : null,
      createdAt: t?.createdAt ?? now,
      updatedAt: t?.updatedAt ?? now,
      version: t?.version ?? 1,
      deleted: t?.deleted ?? false,
    );
    await scope.data.saveTask(next);

    // Schedule a real Android reminder when a time is set.
    if (_time != null && _due != null) {
      await tryScheduleTaskReminder(next);
    }

    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, t == null ? 'کار ایجاد شد' : 'کار ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final projects = scope.data.projects;

    return _FormScaffold(
      title: widget.task == null ? 'کار جدید' : 'ویرایش کار',
      onSave: _saving ? null : _save,
      saveLabel: 'ذخیره',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'عنوان',
              required: true,
              controller: _title,
              hint: 'مثلاً «ویرایش فایل‌های آرشیو»',
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'عنوان الزامی است'
                  : null,
            ),
            _Field(
              label: 'توضیحات',
              controller: _notes,
              maxLines: 4,
              hint: 'جزئیات (اختیاری)',
            ),
            if (projects.isNotEmpty)
              _Dropdown<String?>(
                label: 'پروژه',
                value: _project,
                items: [null, ...projects.map((p) => p.id)],
                labelOf: (id) =>
                    id == null ? 'بدون پروژه' : _nameOf(projects, id),
                onChanged: (v) => setState(() => _project = v),
              ),
            _Dropdown<String>(
              label: 'وضعیت',
              value: _status,
              items: const ['todo', 'doing', 'done'],
              labelOf: statusLabel,
              onChanged: (v) => setState(() => _status = v ?? 'todo'),
            ),
            _Dropdown<int>(
              label: 'اولویت',
              value: _priority,
              items: const [0, 1, 2, 3],
              labelOf: priorityLabel,
              onChanged: (v) => setState(() => _priority = v ?? 1),
            ),
            _Dropdown<String>(
              label: 'دسته',
              value: _category,
              items: _categories,
              labelOf: Fmt.categoryFa,
              onChanged: (v) => setState(() => _category = v ?? 'personal'),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _DateField(
                    label: 'تاریخ شروع',
                    value: _start,
                    onChanged: (v) => setState(() => _start = v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateField(
                    label: 'مهلت',
                    value: _due,
                    onChanged: (v) => setState(() => _due = v),
                  ),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _TimeField(
                    label: 'ساعت اجرا',
                    value: _time,
                    onChanged: (v) => setState(() => _time = v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Dropdown<String?>(
                    label: 'تکرار',
                    value: _recurring,
                    items: const [null, 'daily', 'weekly', 'monthly'],
                    labelOf: (r) => switch (r) {
                      null => 'بدون تکرار',
                      'daily' => 'روزانه',
                      'weekly' => 'هفتگی',
                      _ => 'ماهانه',
                    },
                    onChanged: (v) => setState(() => _recurring = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AmosSpacing.lg),
            if (widget.task != null)
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف کار',
                    message: '«${_title.text}» حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeTask(widget.task!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف کار'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _nameOf(List<Project> list, String id) {
    for (final p in list) {
      if (p.id == id) return p.name;
    }
    return id;
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AmosSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AmosType.caption),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final parts = (value ?? '09:00').split(':');
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: int.tryParse(parts[0]) ?? 9,
                        minute: parts.length > 1
                            ? (int.tryParse(parts[1]) ?? 0)
                            : 0,
                      ),
                    );
                    if (picked != null) {
                      onChanged(
                          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                    }
                  },
                  icon: const Icon(Icons.schedule, size: 15),
                  label: Text(value ?? 'انتخاب ساعت',
                      style: AmosType.bodySmall),
                  style: OutlinedButton.styleFrom(
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                ),
              ),
              if (value != null)
                IconButton(
                  tooltip: 'حذف ساعت',
                  onPressed: () => onChanged(null),
                  icon: const Icon(Icons.clear, size: 16),
                  color: AmosColors.textMuted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- Event

class _EventEditor extends StatefulWidget {
  const _EventEditor({this.event});
  final CalEvent? event;

  @override
  State<_EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends State<_EventEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.event?.title ?? '');
  late final _location =
      TextEditingController(text: widget.event?.location ?? '');
  late final _notes = TextEditingController(text: widget.event?.notes ?? '');
  late String _startAt =
      widget.event?.startAt ?? DateTime.now().toIso8601String();
  late String? _endAt = widget.event?.endAt;
  late bool _allDay = widget.event?.allDay ?? false;
  late String _category = widget.event?.category ?? 'personal';
  bool _saving = false;

  static const _categories = [
    'personal',
    'business',
    'meeting',
    'health',
    'life',
    'finance',
  ];

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final e = widget.event;
    final now = nowIso();
    final next = CalEvent(
      id: e?.id ?? newId(),
      title: _title.text.trim(),
      startAt: _startAt,
      endAt: _endAt,
      allDay: _allDay,
      location: _location.text.trim(),
      category: _category,
      reminderAt: e?.reminderAt,
      notes: _notes.text.trim(),
      projectId: e?.projectId,
      createdAt: e?.createdAt ?? now,
      updatedAt: e?.updatedAt ?? now,
      version: e?.version ?? 1,
      deleted: e?.deleted ?? false,
    );
    await scope.data.saveEvent(next);
    if (!_allDay) {
      await tryScheduleEventReminder(next);
    }
    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, e == null ? 'رویداد ایجاد شد' : 'رویداد ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);
    final start = DateTime.tryParse(_startAt) ?? DateTime.now();

    return _FormScaffold(
      title: widget.event == null ? 'رویداد جدید' : 'ویرایش رویداد',
      onSave: _saving ? null : _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'عنوان',
              required: true,
              controller: _title,
              hint: 'مثلاً «جلسه هفتگی»',
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'عنوان الزامی است'
                  : null,
            ),
            _Field(
              label: 'مکان',
              controller: _location,
              hint: 'اختیاری',
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('تمام روز', style: AmosType.body),
              trailing: Switch(
                value: _allDay,
                onChanged: (v) => setState(() => _allDay = v),
              ),
            ),
            _DateField(
              label: 'تاریخ',
              value: _startAt.substring(0, 10),
              allowClear: false,
              onChanged: (v) {
                if (v == null) return;
                final t = _startAt.substring(11, 16);
                setState(() => _startAt = '$v${_allDay ? 'T00:00' : 'T$t'}');
              },
            ),
            if (!_allDay)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _TimeField(
                      label: 'ساعت شروع',
                      value: _startAt.substring(11, 16),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() =>
                            _startAt = '${_startAt.substring(0, 10)}T$v');
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TimeField(
                      label: 'ساعت پایان',
                      value: _endAt == null
                          ? null
                          : _endAt!.substring(11, 16),
                      onChanged: (v) {
                        if (v == null) {
                          setState(() => _endAt = null);
                          return;
                        }
                        final d = _endAt?.substring(0, 10) ??
                            _startAt.substring(0, 10);
                        setState(() => _endAt = '$d' 'T$v');
                      },
                    ),
                  ),
                ],
              ),
            _Dropdown<String>(
              label: 'دسته',
              value: _category,
              items: _categories,
              labelOf: Fmt.categoryFa,
              onChanged: (v) => setState(() => _category = v ?? 'personal'),
            ),
            _Field(
              label: 'یادداشت',
              controller: _notes,
              maxLines: 3,
            ),
            if (widget.event != null) ...[
              const SizedBox(height: AmosSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف رویداد',
                    message: '«${_title.text}» حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeEvent(widget.event!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف رویداد'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------- Transaction

class _TxEditor extends StatefulWidget {
  const _TxEditor({this.tx});
  final Transaction? tx;

  @override
  State<_TxEditor> createState() => _TxEditorState();
}

class _TxEditorState extends State<_TxEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
      text: widget.tx == null ? '' : Fmt.toEn(widget.tx!.amount));
  late final _desc = TextEditingController(text: widget.tx?.description ?? '');
  late String _type = widget.tx?.type ?? 'expense';
  late String _category = widget.tx?.category ?? 'general';
  late String? _account = widget.tx?.accountId;
  late String? _project = widget.tx?.projectId;
  late String _date = widget.tx?.occurredAt ?? Fmt.isoDate(DateTime.now());
  bool _saving = false;

  static const _categories = [
    'general',
    'food',
    'transport',
    'rent',
    'health',
    'education',
    'entertainment',
    'salary',
    'investment',
    'project',
  ];

  @override
  void dispose() {
    _amount.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = double.tryParse(_amount.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      showAmosSnack(context, 'مبلغ را به درستی وارد کنید', error: true);
      return;
    }
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final t = widget.tx;
    final now = nowIso();
    final next = Transaction(
      id: t?.id ?? newId(),
      type: _type,
      amount: amount,
      category: _category,
      accountId: _account,
      projectId: _project,
      description: _desc.text.trim(),
      occurredAt: _date,
      createdAt: t?.createdAt ?? now,
      updatedAt: t?.updatedAt ?? now,
      version: t?.version ?? 1,
      deleted: t?.deleted ?? false,
    );
    await scope.data.saveTransaction(next);
    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, t == null ? 'تراکنش ثبت شد' : 'تراکنش ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final accounts = scope.data.accounts;
    final projects = scope.data.projects;

    return _FormScaffold(
      title: widget.tx == null ? 'تراکنش جدید' : 'ویرایش تراکنش',
      onSave: _saving ? null : _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _TypeChip(
                    label: 'درآمد',
                    selected: _type == 'income',
                    color: AmosColors.success,
                    onTap: () => setState(() => _type = 'income'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TypeChip(
                    label: 'هزینه',
                    selected: _type == 'expense',
                    color: AmosColors.error,
                    onTap: () => setState(() => _type = 'expense'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AmosSpacing.md),
            _Field(
              label: 'مبلغ',
              required: true,
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              hint: 'عدد، بدون واحد پول',
              validator: (v) {
                final n = double.tryParse((v ?? '').replaceAll(',', ''));
                if (n == null || n <= 0) return 'مبلغ نامعتبر است';
                return null;
              },
            ),
            _Dropdown<String>(
              label: 'دسته',
              value: _category,
              items: _categories,
              labelOf: Fmt.categoryFa,
              onChanged: (v) => setState(() => _category = v ?? 'general'),
            ),
            if (accounts.isNotEmpty)
              _Dropdown<String?>(
                label: 'حساب',
                value: _account,
                items: [null, ...accounts.map((a) => a.id)],
                labelOf: (id) => id == null
                    ? 'بدون حساب'
                    : accounts.firstWhere((a) => a.id == id).name,
                onChanged: (v) => setState(() => _account = v),
              ),
            if (projects.isNotEmpty)
              _Dropdown<String?>(
                label: 'پروژه',
                value: _project,
                items: [null, ...projects.map((p) => p.id)],
                labelOf: (id) => id == null
                    ? 'بدون پروژه'
                    : projects.firstWhere((p) => p.id == id).name,
                onChanged: (v) => setState(() => _project = v),
              ),
            _DateField(
              label: 'تاریخ',
              value: _date,
              allowClear: false,
              onChanged: (v) => setState(() => _date = v ?? _date),
            ),
            _Field(
              label: 'شرح',
              controller: _desc,
              hint: 'اختیاری',
            ),
            if (widget.tx != null) ...[
              const SizedBox(height: AmosSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف تراکنش',
                    message: 'این تراکنش حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeTransaction(widget.tx!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف تراکنش'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AmosRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(.14) : AmosColors.surface,
          borderRadius: BorderRadius.circular(AmosRadius.md),
          border: Border.all(
            color: selected ? color : AmosColors.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          style: AmosType.button.copyWith(
            color: selected ? color : AmosColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Note

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({this.note});
  final Note? note;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.note?.title ?? '');
  late final _body = TextEditingController(text: widget.note?.body ?? '');
  late final _tags = TextEditingController(text: widget.note?.tags ?? '');
  late String _folder = widget.note?.folder ?? 'general';
  late bool _pinned = widget.note?.pinned ?? false;
  bool _saving = false;

  static const _folders = [
    'general',
    'business',
    'artist',
    'reference',
    'journal',
  ];

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final n = widget.note;
    final now = nowIso();
    final next = Note(
      id: n?.id ?? newId(),
      title: _title.text.trim(),
      body: _body.text.trim(),
      folder: _folder,
      tags: _tags.text.trim(),
      pinned: _pinned,
      createdAt: n?.createdAt ?? now,
      updatedAt: n?.updatedAt ?? now,
      version: n?.version ?? 1,
      deleted: n?.deleted ?? false,
    );
    await scope.data.saveNote(next);
    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, n == null ? 'یادداشت ذخیره شد' : 'یادداشت ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);

    return _FormScaffold(
      title: widget.note == null ? 'یادداشت جدید' : 'ویرایش یادداشت',
      onSave: _saving ? null : _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'عنوان',
              required: true,
              controller: _title,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'عنوان الزامی است'
                  : null,
            ),
            _Field(
              label: 'متن',
              controller: _body,
              maxLines: 14,
              hint: 'محتوای یادداشت…',
            ),
            _Dropdown<String>(
              label: 'پوشه',
              value: _folder,
              items: _folders,
              labelOf: Fmt.folderFa,
              onChanged: (v) => setState(() => _folder = v ?? 'general'),
            ),
            _Field(
              label: 'برچسب‌ها (با ویرگول)',
              controller: _tags,
              hint: 'مثلاً ایده، آرشیو',
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('سنجاق‌شده', style: AmosType.body),
              value: _pinned,
              onChanged: (v) => setState(() => _pinned = v),
            ),
            if (widget.note != null) ...[
              const SizedBox(height: AmosSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف یادداشت',
                    message: '«${_title.text}» حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeNote(widget.note!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف یادداشت'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- Project

class _ProjectEditor extends StatefulWidget {
  const _ProjectEditor({this.project});
  final Project? project;

  @override
  State<_ProjectEditor> createState() => _ProjectEditorState();
}

class _ProjectEditorState extends State<_ProjectEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.project?.name ?? '');
  late final _desc =
      TextEditingController(text: widget.project?.description ?? '');
  late final _objective =
      TextEditingController(text: widget.project?.objective ?? '');
  late final _budget = TextEditingController(
      text: widget.project == null || widget.project!.budget == 0
          ? ''
          : Fmt.toEn(widget.project!.budget));
  late String _status = widget.project?.status ?? 'active';
  late int _progress = widget.project?.progress ?? 0;
  late String? _start = widget.project?.startDate;
  late String? _due = widget.project?.dueDate;
  late String _color = widget.project?.color ?? '#D32F2F';
  bool _saving = false;

  static const _colors = [
    '#D32F2F',
    '#8A8F98',
    '#B8A47E',
    '#5C7A6B',
    '#7A6F9B',
    '#3E8E5A',
    '#D9822B',
  ];

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _objective.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final p = widget.project;
    final now = nowIso();
    final next = Project(
      id: p?.id ?? newId(),
      name: _name.text.trim(),
      description: _desc.text.trim(),
      objective: _objective.text.trim(),
      budget: double.tryParse(_budget.text.replaceAll(',', '')) ?? 0,
      currency: p?.currency ?? 'IRR',
      status: _status,
      progress: _progress,
      startDate: _start,
      dueDate: _due,
      color: _color,
      createdAt: p?.createdAt ?? now,
      updatedAt: p?.updatedAt ?? now,
      version: p?.version ?? 1,
      deleted: p?.deleted ?? false,
    );
    await scope.data.saveProject(next);
    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, p == null ? 'پروژه ایجاد شد' : 'پروژه ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);

    return _FormScaffold(
      title: widget.project == null ? 'پروژه جدید' : 'ویرایش پروژه',
      onSave: _saving ? null : _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'نام پروژه',
              required: true,
              controller: _name,
              hint: 'مثلاً «AFTER EDIT»',
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'نام الزامی است'
                  : null,
            ),
            _Field(
              label: 'شرح',
              controller: _desc,
              maxLines: 3,
            ),
            _Field(
              label: 'هدف',
              controller: _objective,
              maxLines: 2,
            ),
            _Field(
              label: 'بودجه',
              controller: _budget,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              hint: 'اختیاری',
            ),
            _Dropdown<String>(
              label: 'وضعیت',
              value: _status,
              items: const ['active', 'paused', 'done'],
              labelOf: projectStatusLabel,
              onChanged: (v) => setState(() => _status = v ?? 'active'),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AmosSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('پیشرفت: ${Fmt.toFa(_progress)}٪',
                      style: AmosType.caption),
                  const SizedBox(height: 6),
                  Slider(
                    value: _progress.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 20,
                    label: '${Fmt.toFa(_progress)}٪',
                    onChanged: (v) =>
                        setState(() => _progress = v.round()),
                  ),
                ],
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _DateField(
                    label: 'شروع',
                    value: _start,
                    onChanged: (v) => setState(() => _start = v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateField(
                    label: 'پایان',
                    value: _due,
                    onChanged: (v) => setState(() => _due = v),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: AmosSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('رنگ', style: AmosType.caption),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      for (final c in _colors)
                        InkWell(
                          onTap: () => setState(() => _color = c),
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Color(
                                  int.parse(c.replaceFirst('#', '0xFF'),
                                      radix: 16)),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: _color == c
                                    ? AmosColors.boneWhite
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (widget.project != null) ...[
              const SizedBox(height: AmosSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف پروژه',
                    message:
                        '«${_name.text}» و همه پیوندهایش حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeProject(widget.project!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف پروژه'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- Contact

class _ContactEditor extends StatefulWidget {
  const _ContactEditor({this.contact});
  final Contact? contact;

  @override
  State<_ContactEditor> createState() => _ContactEditorState();
}

class _ContactEditorState extends State<_ContactEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.contact?.name ?? '');
  late final _phone = TextEditingController(text: widget.contact?.phone ?? '');
  late final _email = TextEditingController(text: widget.contact?.email ?? '');
  late final _notes = TextEditingController(text: widget.contact?.notes ?? '');
  late String _category = widget.contact?.category ?? 'personal';
  bool _saving = false;

  static const _categories = [
    'personal',
    'business',
    'artist',
    'customer',
    'supplier',
  ];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final c = widget.contact;
    final now = nowIso();
    final next = Contact(
      id: c?.id ?? newId(),
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      email: _email.text.trim(),
      category: _category,
      notes: _notes.text.trim(),
      lastContactAt: c?.lastContactAt ?? now,
      createdAt: c?.createdAt ?? now,
      updatedAt: c?.updatedAt ?? now,
      version: c?.version ?? 1,
      deleted: c?.deleted ?? false,
    );
    await scope.data.saveContact(next);
    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, c == null ? 'مخاطب ذخیره شد' : 'مخاطب ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);

    return _FormScaffold(
      title: widget.contact == null ? 'مخاطب جدید' : 'ویرایش مخاطب',
      onSave: _saving ? null : _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'نام',
              required: true,
              controller: _name,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'نام الزامی است'
                  : null,
            ),
            _Field(
              label: 'تلفن',
              controller: _phone,
              keyboardType: TextInputType.phone,
            ),
            _Field(
              label: 'ایمیل',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
            ),
            _Dropdown<String>(
              label: 'دسته',
              value: _category,
              items: _categories,
              labelOf: Fmt.categoryFa,
              onChanged: (v) => setState(() => _category = v ?? 'personal'),
            ),
            _Field(label: 'یادداشت', controller: _notes, maxLines: 3),
            if (widget.contact != null) ...[
              const SizedBox(height: AmosSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف مخاطب',
                    message: '«${_name.text}» حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeContact(widget.contact!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف مخاطب'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Goal

class _GoalEditor extends StatefulWidget {
  const _GoalEditor({this.goal});
  final Goal? goal;

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.goal?.title ?? '');
  late String _horizon = widget.goal?.horizon ?? 'mid';
  late String _category = widget.goal?.category ?? 'personal';
  late String _status = widget.goal?.status ?? 'active';
  late int _progress = widget.goal?.progress ?? 0;
  late String? _dueAt = widget.goal?.dueAt;
  bool _saving = false;

  static const _horizons = ['short', 'mid', 'long'];
  static const _statuses = ['active', 'paused', 'done', 'dropped'];
  static const _categories = [
    'personal',
    'career',
    'finance',
    'health',
    'learning',
    'project',
  ];

  static String _horizonFa(String v) => switch (v) {
        'short' => 'کوتاه‌مدت',
        'long' => 'بلندمدت',
        _ => 'میان‌مدت',
      };

  static String _statusFa(String v) => switch (v) {
        'paused' => 'متوقف',
        'done' => 'تمام‌شده',
        'dropped' => 'رهاشده',
        _ => 'فعال',
      };

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final g = widget.goal;
    final now = nowIso();
    final next = Goal(
      id: g?.id ?? newId(),
      title: _title.text.trim(),
      horizon: _horizon,
      category: _category,
      status: _status,
      progress: _progress,
      dueAt: _dueAt,
      createdAt: g?.createdAt ?? now,
      updatedAt: g?.updatedAt ?? now,
      version: g?.version ?? 1,
      deleted: g?.deleted ?? false,
    );
    await scope.data.saveGoal(next);
    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, g == null ? 'هدف ذخیره شد' : 'هدف ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);

    return _FormScaffold(
      title: widget.goal == null ? 'هدف جدید' : 'ویرایش هدف',
      onSave: _saving ? null : _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'عنوان هدف',
              required: true,
              controller: _title,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'عنوان الزامی است'
                  : null,
            ),
            _Dropdown<String>(
              label: 'افق زمانی',
              value: _horizon,
              items: _horizons,
              labelOf: _horizonFa,
              onChanged: (v) => setState(() => _horizon = v ?? 'mid'),
            ),
            _Dropdown<String>(
              label: 'دسته',
              value: _category,
              items: _categories,
              labelOf: Fmt.categoryFa,
              onChanged: (v) => setState(() => _category = v ?? 'personal'),
            ),
            _Dropdown<String>(
              label: 'وضعیت',
              value: _status,
              items: _statuses,
              labelOf: _statusFa,
              onChanged: (v) => setState(() => _status = v ?? 'active'),
            ),
            const SizedBox(height: AmosSpacing.sm),
            Text('پیشرفت — ${Fmt.toFa(_progress)}٪', style: AmosType.bodySmall),
            Slider(
              value: _progress.toDouble(),
              min: 0,
              max: 100,
              divisions: 20,
              label: '${Fmt.toFa(_progress)}٪',
              onChanged: (v) => setState(() => _progress = v.round()),
            ),
            _DateField(
              label: 'مهلت',
              value: _dueAt,
              onChanged: (v) => setState(() => _dueAt = v),
            ),
            if (widget.goal != null) ...[
              const SizedBox(height: AmosSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف هدف',
                    message: '«${_title.text}» حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeGoal(widget.goal!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف هدف'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- Habit

class _HabitEditor extends StatefulWidget {
  const _HabitEditor({this.habit});
  final Habit? habit;

  @override
  State<_HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<_HabitEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.habit?.name ?? '');
  late String _frequency = widget.habit?.frequency ?? 'daily';
  late int _target = widget.habit?.target ?? 1;
  bool _saving = false;

  static const _frequencies = ['daily', 'weekly', 'monthly'];

  static String _freqFa(String v) => switch (v) {
        'weekly' => 'هفتگی',
        'monthly' => 'ماهانه',
        _ => 'روزانه',
      };

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final h = widget.habit;
    final now = nowIso();
    final next = Habit(
      id: h?.id ?? newId(),
      name: _name.text.trim(),
      frequency: _frequency,
      target: _target,
      streak: h?.streak ?? 0,
      bestStreak: h?.bestStreak ?? 0,
      lastDoneAt: h?.lastDoneAt,
      createdAt: h?.createdAt ?? now,
      updatedAt: h?.updatedAt ?? now,
      version: h?.version ?? 1,
      deleted: h?.deleted ?? false,
    );
    await scope.data.saveHabit(next);
    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, h == null ? 'عادت ذخیره شد' : 'عادت ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);

    return _FormScaffold(
      title: widget.habit == null ? 'عادت جدید' : 'ویرایش عادت',
      onSave: _saving ? null : _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'نام عادت',
              required: true,
              controller: _name,
              hint: 'مثلاً ورزش صبحگاهی',
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'نام الزامی است'
                  : null,
            ),
            _Dropdown<String>(
              label: 'تناوب',
              value: _frequency,
              items: _frequencies,
              labelOf: _freqFa,
              onChanged: (v) => setState(() => _frequency = v ?? 'daily'),
            ),
            _Dropdown<String>(
              label: 'هدف در هر دوره',
              value: '${_target}x',
              items: ['1x', '2x', '3x', '5x', '7x'],
              labelOf: (v) => '${Fmt.toFa(int.parse(v.replaceAll('x', '')))} بار',
              onChanged: (v) => setState(
                  () => _target = int.parse((v ?? '1x').replaceAll('x', ''))),
            ),
            if (widget.habit != null) ...[
              const SizedBox(height: AmosSpacing.sm),
              DetailRow('رکورد فعلی', '${Fmt.toFa(widget.habit!.streak)} روز',
                  icon: Icons.local_fire_department_outlined),
              DetailRow('بهترین رکورد',
                  '${Fmt.toFa(widget.habit!.bestStreak)} روز',
                  icon: Icons.emoji_events_outlined),
              const SizedBox(height: AmosSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف عادت',
                    message: '«${_name.text}» حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeHabit(widget.habit!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف عادت'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- Health log

class _HealthEditor extends StatefulWidget {
  const _HealthEditor({this.log});
  final HealthLog? log;

  @override
  State<_HealthEditor> createState() => _HealthEditorState();
}

class _HealthEditorState extends State<_HealthEditor> {
  final _formKey = GlobalKey<FormState>();
  late String _metric = widget.log?.metric ?? 'sleep';
  late final _value = TextEditingController(
      text: widget.log == null ? '' : _fmtValue(widget.log!.value));
  late final _note = TextEditingController(text: widget.log?.note ?? '');
  late String _day = widget.log?.day ?? _today();
  bool _saving = false;

  static const _metrics = [
    'sleep',
    'weight',
    'stress',
    'energy',
    'steps',
    'exercise',
    'water',
    'meditation',
  ];

  static String _fmtValue(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : '$v';

  static String _today() {
    final n = DateTime.now();
    return '${n.year.toString().padLeft(4, '0')}-'
        '${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  static String _metricFa(String v) => switch (v) {
        'sleep' => 'خواب (ساعت)',
        'weight' => 'وزن (کیلو)',
        'stress' => 'استرس (۱–۱۰)',
        'energy' => 'انرژی (۱–۱۰)',
        'steps' => 'گام',
        'exercise' => 'ورزش (دقیقه)',
        'water' => 'آب (لیتر)',
        'meditation' => 'مدیتیشن (دقیقه)',
        _ => v,
      };

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final scope = AppScope.read(context);
    final l = widget.log;
    final now = nowIso();
    final next = HealthLog(
      id: l?.id ?? newId(),
      day: _day,
      metric: _metric,
      value: double.tryParse(_value.text.trim()) ?? 0,
      note: _note.text.trim(),
      createdAt: l?.createdAt ?? now,
      updatedAt: l?.updatedAt ?? now,
      version: l?.version ?? 1,
      deleted: l?.deleted ?? false,
    );
    await scope.data.saveHealthLog(next);
    if (!mounted) return;
    Navigator.pop(context);
    showAmosSnack(context, l == null ? 'ثبت شد' : 'ویرایش شد');
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);

    return _FormScaffold(
      title: widget.log == null ? 'ثبت سلامت' : 'ویرایش ثبت',
      onSave: _saving ? null : _save,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Dropdown<String>(
              label: 'شاخص',
              value: _metric,
              items: _metrics,
              labelOf: _metricFa,
              onChanged: (v) => setState(() => _metric = v ?? 'sleep'),
            ),
            _Field(
              label: 'مقدار',
              required: true,
              controller: _value,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) =>
                  (v == null || double.tryParse(v.trim()) == null)
                      ? 'عدد وارد کنید'
                      : null,
            ),
            _DateField(
              label: 'تاریخ',
              value: _day,
              allowClear: false,
              onChanged: (v) => setState(() => _day = v ?? _day),
            ),
            _Field(label: 'یادداشت', controller: _note, maxLines: 2),
            const SizedBox(height: AmosSpacing.sm),
            Text(
              'AMIR OS روندها را گزارش می‌کند و هیچ ادعای تشخیص پزشکی ندارد.',
              style: AmosType.caption,
            ),
            if (widget.log != null) ...[
              const SizedBox(height: AmosSpacing.md),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await confirmDestructive(
                    context,
                    title: 'حذف ثبت',
                    message: 'این ثبت حذف شود؟',
                  );
                  if (ok && mounted) {
                    await scope.data.removeHealthLog(widget.log!);
                    if (mounted) Navigator.pop(context);
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('حذف ثبت'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AmosColors.error,
                  side: const BorderSide(color: AmosColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Schedules a real Android alarm for a task with a due date + time.
/// Returns quietly when the platform channel is unavailable (Windows).
Future<void> tryScheduleTaskReminder(Task task) async {
  try {
    if (task.dueDate == null || task.scheduledTime == null) return;
    final at = DateTime.parse('${task.dueDate} ${task.scheduledTime}:00');
    if (at.isBefore(DateTime.now())) return;
    await AlarmChannel.schedule(
      id: task.id.hashCode & 0x7fffffff,
      title: 'کار: ${task.title}',
      body: 'زمان اجرای کار فرا رسید',
      at: at,
    );
  } catch (_) {
    // No alarm support on this platform — never break the save flow.
  }
}

/// Schedules a real Android alarm for an event reminder.
Future<void> tryScheduleEventReminder(CalEvent event) async {
  try {
    var at = DateTime.tryParse(event.reminderAt ?? event.startAt);
    if (at == null) return;
    at = at.subtract(const Duration(minutes: 15));
    if (at.isBefore(DateTime.now())) return;
    await AlarmChannel.schedule(
      id: event.id.hashCode & 0x7fffffff,
      title: 'رویداد: ${event.title}',
      body: event.location.isEmpty
          ? 'شروع رویداد در ۱۵ دقیقه دیگر'
          : '${event.location} — شروع در ۱۵ دقیقه دیگر',
      at: at,
    );
  } catch (_) {
    // Same as above.
  }
}

/// Thin wrapper over the Android AlarmManager/Notification channel.
class AlarmChannel {
  static const MethodChannel _channel =
      MethodChannel('com.amiros.amir_os/alarms');

  static Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {
    try {
      await _channel.invokeMethod<void>('schedule', <String, Object?>{
        'id': id,
        'title': title,
        'body': body,
        'at': at.millisecondsSinceEpoch,
      });
    } on MissingPluginException {
      // Windows / tests — reminders are in-app there.
    } on PlatformException {
      // Permission missing (exact alarms) — ignore, the in-app list still
      // shows the item.
    }
  }

  static Future<void> cancel(int id) async {
    try {
      await _channel.invokeMethod<void>('cancel', id);
    } catch (_) {}
  }
}
