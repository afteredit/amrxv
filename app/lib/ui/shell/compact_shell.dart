import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../core/theme_style.dart';
import '../widgets/common.dart';
import '../../state/app_scope.dart';
import '../pages/dashboard/dashboard_page.dart';
import '../pages/more/more_page.dart';
import '../pages/settings/settings_page.dart';
import '../pages/shell_helpers.dart';
import 'desktop_shell.dart' show kNavItems, NavItem;

/// Bottom-navigation shell used on phones, tablets and narrow windows.
///
/// On Android this sits above the launcher home (see [AndroidHomeShell]);
/// on Windows narrow widths it replaces the sidebar.
class CompactShell extends StatefulWidget {
  const CompactShell({super.key, this.initialIndex = 0, this.embedded = false});

  final int initialIndex;

  /// When true the shell hides its own bottom bar (it is hosted inside
  /// another bottom-navigation shell, e.g. the Android launcher).
  final bool embedded;

  @override
  State<CompactShell> createState() => _CompactShellState();
}

class _CompactShellState extends State<CompactShell> {
  late int _index = widget.initialIndex;

  static const _primary = ['dashboard', 'life', 'calendar', 'finance', 'more'];

  List<NavItem> get _items {
    final byId = {for (final n in kNavItems) n.id: n};
    return [
      byId['dashboard']!,
      byId['life']!,
      byId['calendar']!,
      byId['finance']!,
      NavItem(
        id: 'more',
        fa: 'بیشتر',
        en: 'More',
        icon: Icons.grid_view_outlined,
        builder: (_) => const MorePage(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final items = _items;
    final current = items[_index];

    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      appBar: AppBar(
        title: widget.embedded
            ? Text(current.fa, style: AmosType.h3.copyWith(fontSize: 15))
            : Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AmosColors.primary,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const Text(
                      'A',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('AMIR OS',
                      style: AmosType.h3
                          .copyWith(fontSize: 14, letterSpacing: 1.6)),
                ],
              ),
        actions: [
          IconButton(
            tooltip: 'جستجو',
            onPressed: () => openGlobalSearch(context),
            icon: const Icon(Icons.search, size: 20),
          ),
          IconButton(
            tooltip: 'اعلان‌ها',
            onPressed: () => openNotifications(context),
            icon: Badge(
              isLabelVisible: scope.data.unreadNotifications > 0,
              label: Text(Fmt.toFa(scope.data.unreadNotifications)),
              backgroundColor: AmosColors.primary,
              child: const Icon(Icons.notifications_none, size: 21),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.embedded) _EmbeddedNavBar(
            items: items,
            index: _index,
            onSelect: (i) => setState(() => _index = i),
          ),
          Expanded(child: current.builder(context)),
        ],
      ),
      bottomNavigationBar: widget.embedded
          ? null
          : GlassPanel(
            radius: AmosStyleScope.tokens.navRadius,
              color: AmosStyleScope.tokens.navFill,
              border: const Border(top: BorderSide(color: AmosGlass.edge)),
              child: SafeArea(
                child: SizedBox(
                  height: 62,
                  child: Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: _BottomItem(
                            item: items[i],
                            selected: i == _index,
                            onTap: () => setState(() => _index = i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

/// Horizontal section switcher shown when the shell is embedded inside the
/// Android launcher's bottom navigation.
class _EmbeddedNavBar extends StatelessWidget {
  const _EmbeddedNavBar({
    required this.items,
    required this.index,
    required this.onSelect,
  });

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: const BoxDecoration(
        color: AmosColors.surface,
        border: Border(bottom: BorderSide(color: AmosColors.border)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final it = items[i];
          final sel = i == index;
          return InkWell(
            onTap: () => onSelect(i),
            borderRadius: BorderRadius.circular(AmosRadius.sm),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: sel ? AmosColors.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(AmosRadius.sm),
                border: Border.all(
                  color: sel ? AmosColors.primary : AmosColors.border,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(it.icon,
                      size: 14,
                      color: sel ? AmosColors.primary : AmosColors.textMuted),
                  const SizedBox(width: 6),
                  Text(
                    it.fa,
                    style: AmosType.caption.copyWith(
                      color: sel ? AmosColors.primary : AmosColors.textSecondary,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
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

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? AmosColors.primary : AmosColors.textMuted;
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(item.icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            item.fa,
            style: AmosType.caption.copyWith(
              color: color,
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
