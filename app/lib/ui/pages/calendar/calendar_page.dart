import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';
import '../editors.dart';

/// Persian-first calendar (Jalali) with Gregorian reference, month grid and
/// an agenda list of the selected day.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late Jalali _visible = Jalali.fromDateTime(DateTime.now());
  late DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final now = DateTime.now();
    final todayJ = Jalali.fromDateTime(now);

    // Events of the whole visible month.
    final monthStart = DateTime(_visible.year, _visible.month, 1);
    final monthEnd = DateTime(_visible.year, _visible.month + 1, 0);
    final monthEvents = scope.repos
        .events(
          from: DateTime(monthStart.year, monthStart.month, monthStart.day, 0),
          to: DateTime(monthEnd.year, monthEnd.month, monthEnd.day, 23, 59),
        )
        .toList();

    final selectedEvents = scope.repos
        .events(
          from: DateTime(_selected.year, _selected.month, _selected.day, 0),
          to: DateTime(_selected.year, _selected.month, _selected.day, 23, 59),
        )
        .toList();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('تقویم',
                    style: AmosType.h1.copyWith(fontSize: 20)),
              ),
              AmosButton(
                label: 'رویداد جدید',
                icon: Icons.add,
                onPressed: () => openEventEditor(context),
              ),
            ],
          ),
          const SizedBox(height: AmosSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AmosSpacing.lg),
            decoration: BoxDecoration(
              color: AmosColors.surface,
              borderRadius: BorderRadius.circular(AmosRadius.md),
              border: Border.all(color: AmosColors.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'ماه قبل',
                      onPressed: () => setState(() => _visible =
                          Jalali(_visible.year, _visible.month - 1, 1)),
                      icon: const Icon(Icons.chevron_right, size: 22),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            '${Jalali.monthNamesFa[_visible.month - 1]} ${Fmt.toFa(_visible.year)}',
                            style: AmosType.h3,
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            '${Fmt.gregorian(DateTime(_visible.year, _visible.month, 1))} (میلادی)',
                            style: AmosType.caption,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'ماه بعد',
                      onPressed: () => setState(() => _visible =
                          Jalali(_visible.year, _visible.month + 1, 1)),
                      icon: const Icon(Icons.chevron_left, size: 22),
                    ),
                    IconButton(
                      tooltip: 'امروز',
                      onPressed: () => setState(() {
                        _visible = todayJ;
                        _selected = now;
                      }),
                      icon: const Icon(Icons.today_outlined, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: AmosSpacing.md),
                _MonthGrid(
                  month: _visible,
                  selected: _selected,
                  today: now,
                  events: monthEvents,
                  onSelect: (d) => setState(() => _selected = d),
                ),
              ],
            ),
          ),
          const SizedBox(height: AmosSpacing.lg),
          Row(
            children: [
              Text(
                'رویدادهای ${Fmt.jalali(_selected)}',
                style: AmosType.h3,
              ),
              const SizedBox(width: 8),
              StatusPill('${Fmt.toFa(selectedEvents.length)} مورد'),
            ],
          ),
          const SizedBox(height: AmosSpacing.sm),
          Container(
            decoration: BoxDecoration(
              color: AmosColors.surface,
              borderRadius: BorderRadius.circular(AmosRadius.md),
              border: Border.all(color: AmosColors.border),
            ),
            padding: const EdgeInsets.all(AmosSpacing.md),
            child: selectedEvents.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'در این روز رویدادی ثبت نشده است.',
                      style: AmosType.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  )
                : Column(
                    children: [
                      for (final e in selectedEvents)
                        _EventTile(event: e),
                    ],
                  ),
          ),
          const SizedBox(height: AmosSpacing.lg),
          PanelCard(
            title: 'برخورد و تداخل رویدادها',
            icon: Icons.compare_arrows_outlined,
            child: Text(
              selectedEvents.length < 2
                  ? 'برای بررسی تداخل، دست‌کم دو رویداد در این روز لازم است.'
                  : _conflictReport(selectedEvents),
              style: AmosType.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  String _conflictReport(List<CalEvent> events) {
    final lines = <String>[];
    for (var i = 0; i < events.length; i++) {
      for (var j = i + 1; j < events.length; j++) {
        if (events[i].overlaps(events[j])) {
          lines.add('«${events[i].title}» با «${events[j].title}» هم‌پوشانی دارد.');
        }
      }
    }
    if (lines.isEmpty) return 'هیچ تداخلی بین رویدادهای این روز وجود ندارد.';
    return lines.join('\n');
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.today,
    required this.events,
    required this.onSelect,
  });

  final Jalali month;
  final DateTime selected;
  final DateTime today;
  final List<CalEvent> events;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final first = Jalali(month.year, month.month, 1);
    final startOffset = first.weekday; // Saturday = 0
    final lastDay = _daysInMonth(month.year, month.month);

    final cells = <Widget>[];
    for (var i = 0; i < startOffset; i++) {
      cells.add(const SizedBox());
    }
    for (var d = 1; d <= lastDay; d++) {
      final g = Jalali(month.year, month.month, d).toGregorian();
      final hasEvent = events.any((e) {
        final s = DateTime.tryParse(e.startAt);
        return s != null &&
            s.year == g.year &&
            s.month == g.month &&
            s.day == g.day;
      });
      final isToday = g.year == today.year &&
          g.month == today.month &&
          g.day == today.day;
      final isSelected = g.year == selected.year &&
          g.month == selected.month &&
          g.day == selected.day;

      cells.add(
        InkWell(
          onTap: () => onSelect(g),
          borderRadius: BorderRadius.circular(AmosRadius.sm),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: isSelected
                  ? AmosColors.primary
                  : (isToday
                      ? AmosColors.primarySoft
                      : Colors.transparent),
              borderRadius: BorderRadius.circular(AmosRadius.sm),
              border: isToday && !isSelected
                  ? Border.all(color: AmosColors.primary.withOpacity(.6))
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  Fmt.toFa(d),
                  style: AmosType.bodySmall.copyWith(
                    color: isSelected
                        ? Colors.white
                        : (isToday
                            ? AmosColors.primary
                            : AmosColors.textPrimary),
                    fontWeight:
                        isSelected || isToday ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                if (hasEvent)
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : AmosColors.primary,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  )
                else
                  const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );
    }

    const weekDays = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

    return Column(
      children: [
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.9,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: [
            for (final w in weekDays)
              Center(
                child: Text(w,
                    style: AmosType.caption
                        .copyWith(color: AmosColors.textMuted)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: cells,
        ),
        const SizedBox(height: AmosSpacing.md),
        Text(
          'تقویم جلالی · ${Jalali.monthNamesFa[month.month - 1]} ${Fmt.toFa(month.year)}',
          style: AmosType.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  int _daysInMonth(int year, int month) {
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    return Jalali.isLeap(year) ? 30 : 29;
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});

  final CalEvent event;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.read(context);
    final start = event.start;
    final end = event.end;

    return InkWell(
      onTap: () => openEventEditor(context, event: event),
      borderRadius: BorderRadius.circular(AmosRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 3,
              height: 40,
              decoration: BoxDecoration(
                color: AmosColors.info,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(event.title,
                      style: AmosType.bodySmall.copyWith(
                          color: AmosColors.textPrimary,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    event.allDay
                        ? 'تمام روز'
                        : '${Fmt.clock(start)}'
                            '${end != null ? ' – ${Fmt.clock(end)}' : ''}'
                            '${event.location.isEmpty ? '' : ' · ${event.location}'}',
                    style: AmosType.caption,
                  ),
                ],
              ),
            ),
            StatusPill(Fmt.categoryFa(event.category)),
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'حذف',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              onPressed: () async {
                final ok = await confirmDestructive(
                  context,
                  title: 'حذف رویداد',
                  message: '«${event.title}» حذف شود؟',
                );
                if (ok && context.mounted) {
                  await scope.data.removeEvent(event);
                }
              },
              icon: const Icon(Icons.delete_outline,
                  size: 17, color: AmosColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
