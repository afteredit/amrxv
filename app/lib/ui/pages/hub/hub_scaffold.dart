import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../core/theme_style.dart';
import '../../widgets/common.dart';

/// One destination inside a hub.
class HubTab {
  const HubTab({
    required this.label,
    required this.icon,
    required this.builder,
  });

  final String label;
  final IconData icon;
  final Widget Function() builder;
}

/// The shared body of a top-level NOVA destination.
///
/// NOVA's navigation collapses eleven always-visible sections into five
/// tabs. A tab that owns more than one domain — *برنامه* holds the calendar,
/// the task list and the habit board — presents them as a segmented row
/// rather than as separate sidebar entries, so the primary bar stays at five
/// and the user still reaches everything in one tap.
///
/// The sub-pages keep their own `PageBody`; this widget only supplies the
/// heading, the segmented control and the `IndexedStack` that preserves each
/// tab's scroll position and state when switching.
class HubScaffold extends StatefulWidget {
  const HubScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tabs,
  });

  final String title;
  final String subtitle;
  final List<HubTab> tabs;

  @override
  State<HubScaffold> createState() => _HubScaffoldState();
}

class _HubScaffoldState extends State<HubScaffold> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final t = AmosStyleScope.tokens;

    // A single tab needs no segmented control — just render it.
    if (widget.tabs.length == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(title: widget.title, subtitle: widget.subtitle),
          Expanded(child: widget.tabs.first.builder()),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(title: widget.title, subtitle: widget.subtitle),
        SizedBox(height: t.gutter - 6),
        _SegmentedRow(
          tabs: widget.tabs,
          index: _index,
          onChanged: (i) => setState(() => _index = i),
        ),
        SizedBox(height: t.gutter - 6),
        Expanded(
          child: IndexedStack(
            index: _index,
            children: [for (final tab in widget.tabs) tab.builder()],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AmosStyleScope.tokens.gutter,
        AmosSpacing.md,
        AmosStyleScope.tokens.gutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AmosType.h1.copyWith(fontSize: 21)),
          const SizedBox(height: 3),
          Text(subtitle, style: AmosType.bodySmall),
        ],
      ),
    );
  }
}

/// A horizontally scrolling pill row. The active tab is the one place the
/// signature red is allowed to speak here, because a selection is a
/// deliberate choice.
class _SegmentedRow extends StatelessWidget {
  const _SegmentedRow({
    required this.tabs,
    required this.index,
    required this.onChanged,
  });

  final List<HubTab> tabs;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final gutter = AmosStyleScope.tokens.gutter;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: gutter),
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final on = i == index;
          final tab = tabs[i];
          return InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: on ? AmosColors.primary : AmosColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: on ? AmosColors.primary : AmosColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    tab.icon,
                    size: 15,
                    color:
                        on ? AmosColors.textOnPrimary : AmosColors.textSecondary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    tab.label,
                    style: AmosType.caption.copyWith(
                      color:
                          on ? AmosColors.textOnPrimary : AmosColors.textPrimary,
                      fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
