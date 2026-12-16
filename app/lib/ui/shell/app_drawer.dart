
import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/installed_apps.dart';
import '../../core/launcher_prefs.dart';
import '../../core/theme.dart';
import '../../state/app_scope.dart';
import '../widgets/common.dart';
export '../../core/installed_apps.dart';

/// The APPS drawer: queries, searches, categorises and launches the real
/// installed applications of the device.
///
/// This is the launcher half of AMIR OS, so it carries the things a real
/// launcher carries rather than a flat list: a smart category rail, a
/// "most used" strip learned from actual launches, an A–Z index for fast
/// scrolling, a configurable icon shape and grid, and a long-press menu that
/// reaches the system's own app-info and uninstall screens.
class AppDrawerTab extends StatefulWidget {
  const AppDrawerTab({super.key});

  @override
  State<AppDrawerTab> createState() => _AppDrawerTabState();
}

class _AppDrawerTabState extends State<AppDrawerTab> {
  final _search = TextEditingController();
  final _gridScroll = ScrollController();

  String _query = '';
  SortMode _sort = SortMode.name;
  bool _loading = true;
  String? _error;
  List<InstalledApp> _apps = [];
  List<InstalledApp> _visible = [];

  /// `null` means "all apps".
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      if (_query != _search.text) {
        setState(() => _query = _search.text);
        _apply();
      }
    });
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _gridScroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final supported = await AppDrawerController.isSupported;
    if (!mounted) return;
    if (!supported) {
      setState(() {
        _loading = false;
        _error =
            'این سکو به فهرست برنامه‌های نصب‌شده دسترسی نمی‌دهد. در ویندوز '
            'معمولاً چنین است؛ در اندروید، دسترسی به بسته‌ها (package visibility) '
            'لازم است.';
      });
      return;
    }

    // The store owns the list so the home screen can reuse it without
    // decoding every icon a second time.
    final scope = AppScope.read(context);
    if (scope.data.installedApps.isEmpty) {
      await scope.data.loadInstalledApps();
    }
    if (!mounted) return;

    final apps = scope.data.installedApps;
    if (apps.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'هیچ برنامه‌ای یافت نشد.';
      });
      return;
    }

    setState(() {
      _apps = apps;
      _loading = false;
    });
    _apply();
  }

  void _apply() {
    final q = _query.trim().toLowerCase();
    final cat = _categoryId;

    var list = _apps.where((a) {
      if (cat != null && categoryForApp(a.label, a.packageName) != cat) {
        return false;
      }
      if (q.isEmpty) return true;
      return a.label.toLowerCase().contains(q) ||
          a.packageName.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case SortMode.name:
        list.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
      case SortMode.packageName:
        list.sort((a, b) => a.packageName.compareTo(b.packageName));
      case SortMode.category:
        list.sort((a, b) {
          final ca = categoryForApp(a.label, a.packageName);
          final cb = categoryForApp(b.label, b.packageName);
          final cmp = ca.compareTo(cb);
          if (cmp != 0) return cmp;
          return a.label.toLowerCase().compareTo(b.label.toLowerCase());
        });
    }
    if (mounted) setState(() => _visible = list);
  }

  /// Counts apps per category so the rail only offers categories that would
  /// actually show something.
  Map<String, int> get _categoryCounts {
    final q = _query.trim().toLowerCase();
    final counts = <String, int>{};
    for (final a in _apps) {
      if (q.isNotEmpty &&
          !a.label.toLowerCase().contains(q) &&
          !a.packageName.toLowerCase().contains(q)) {
        continue;
      }
      final c = categoryForApp(a.label, a.packageName);
      counts[c] = (counts[c] ?? 0) + 1;
    }
    return counts;
  }

  Future<void> _launch(InstalledApp app) async {
    final scope = AppScope.read(context);
    final ok = await AppDrawerController.launch(app.packageName);
    if (!ok) {
      if (mounted) showAmosSnack(context, 'اجرا نشد: ${app.label}', error: true);
      return;
    }
    // Learned behaviour, not telemetry: the count never leaves the device.
    scope.data.recordLaunch(app.packageName);
  }

  /// The long-press menu — the one place a launcher hands off to Android.
  void _appMenu(InstalledApp app) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheet) => Container(
        decoration: BoxDecoration(
          color: AmosColors.surface,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(AmosRadius.xl)),
          border: const Border(top: BorderSide(color: AmosGlass.edgeStrong)),
        ),
        padding: const EdgeInsets.fromLTRB(
            AmosSpacing.lg, AmosSpacing.lg, AmosSpacing.lg, AmosSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIcon(app: app, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(app.label,
                          style: AmosType.body
                              .copyWith(fontWeight: FontWeight.w700)),
                      Text(app.packageName,
                          style: AmosType.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AmosSpacing.md),
            _MenuAction(
              icon: Icons.open_in_new,
              label: 'باز کردن',
              onTap: () {
                Navigator.pop(sheet);
                _launch(app);
              },
            ),
            _MenuAction(
              icon: Icons.info_outline,
              label: 'اطلاعات برنامه',
              onTap: () async {
                Navigator.pop(sheet);
                await AppDrawerController.openAppInfo(app.packageName);
              },
            ),
            _MenuAction(
              icon: Icons.delete_outline,
              label: 'حذف نصب',
              danger: true,
              onTap: () async {
                Navigator.pop(sheet);
                await AppDrawerController.uninstallApp(app.packageName);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Jumps the grid to the first entry starting with [ch].
  void _scrollToLetter(String ch) {
    if (!_gridScroll.hasClients) return;
    final i = _visible.indexWhere(
        (a) => a.label.isNotEmpty && _firstChar(a.label) == ch);
    if (i < 0) return;

    final prefs = AppScope.read(context).data.launcherPrefs;
    final cols = prefs.gridCols;
    final padding = 32.0;
    const spacing = 10.0;
    final screenW = MediaQuery.sizeOf(context).width;
    final cellW = (screenW - padding - spacing * (cols - 1)) / cols;
    // childAspectRatio must match the delegate used below.
    final cellH = cellW / 0.86 + spacing;
    final target = (i / cols).floor() * cellH;
    _gridScroll.animateTo(
      target.clamp(0, _gridScroll.position.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  static String _firstChar(String s) {
    final t = s.trim();
    if (t.isEmpty) return '#';
    return t.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final prefs = scope.data.launcherPrefs;
    final showSuggestions = prefs.showSuggestions &&
        _query.trim().isEmpty &&
        _categoryId == null &&
        !_loading &&
        _error == null;

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AmosSearchField(
                  controller: _search,
                  hint: 'جستجوی برنامه…',
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    StatusPill('${Fmt.toFa(_visible.length)} برنامه'),
                    const SizedBox(width: 8),
                    if (_loading)
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    const Spacer(),
                    _SortMenu(
                      mode: _sort,
                      onChanged: (m) {
                        setState(() => _sort = m);
                        _apply();
                      },
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'تازه‌سازی',
                      onPressed: _load,
                      icon: const Icon(Icons.refresh, size: 18),
                      color: AmosColors.textSecondary,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (prefs.categorize && !_loading && _error == null) ...[
            const SizedBox(height: 8),
            _CategoryRail(
              counts: _categoryCounts,
              selected: _categoryId,
              onSelected: (id) {
                setState(() => _categoryId = id);
                _apply();
              },
            ),
          ],
          if (showSuggestions && scope.data.suggestedApps.isNotEmpty) ...[
            const SizedBox(height: 12),
            SuggestedStrip(
              apps: scope.data.suggestedApps,
              prefs: prefs,
              onLaunch: _launch,
            ),
          ],
          const SizedBox(height: 8),
          Expanded(
            child: _error != null
                ? EmptyState(
                    icon: Icons.error_outline,
                    title: 'دسترسی به فهرست برنامه‌ها',
                    message: _error!,
                    actionLabel: 'تلاش مجدد',
                    onAction: _load,
                  )
                : _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _visible.isEmpty
                        ? EmptyState(
                            icon: Icons.search_off,
                            title: 'برنامه‌ای پیدا نشد',
                            message: _query.trim().isEmpty
                                ? 'در این دسته برنامه‌ای وجود ندارد.'
                                : 'برای «${_query.trim()}» برنامه نصب‌شده‌ای وجود ندارد.',
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _buildGrid(prefs)),
                              if (prefs.showAlphabetIndex)
                                _AlphabetRail(
                                  letters: _visible
                                      .map((a) => _firstChar(a.label))
                                      .toSet()
                                      .toList()
                                    ..sort(),
                                  onTap: _scrollToLetter,
                                ),
                            ],
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(LauncherPrefs prefs) {
    final cols = prefs.gridCols;
    final size = prefs.iconSize;
    return GridView.builder(
      controller: _gridScroll,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        // 0.86 leaves room for a two-line label under the icon.
        childAspectRatio: 0.86,
      ),
      itemCount: _visible.length,
      itemBuilder: (context, i) {
        final app = _visible[i];
        return InkWell(
          onTap: () => _launch(app),
          onLongPress: () => _appMenu(app),
          borderRadius: BorderRadius.circular(AmosRadius.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(app: app, size: size, shape: prefs.shape),
              const SizedBox(height: 7),
              Text(
                app.label,
                style: AmosType.caption.copyWith(
                  color: AmosColors.textPrimary,
                  fontSize: 11,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Icon
// ---------------------------------------------------------------------------

/// A single app icon rendered at the chosen [shape] and [size], with the
/// unread-notification badge the launcher setting asks for.
class AppIcon extends StatelessWidget {
  const AppIcon({
    super.key,
    required this.app,
    this.size = 46,
    this.shape = AmosIconShape.squircle,
    this.badge = 0,
  });

  final InstalledApp app;
  final double size;
  final AmosIconShape shape;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final r = shape.radiusFor(size);
    final Widget glyph = app.iconPng != null
        ? Image.memory(
            app.iconPng!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.apps, color: AmosColors.textSecondary, size: size * .5),
          )
        : Icon(Icons.apps, color: AmosColors.textSecondary, size: size * .5);

    final Widget icon = SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: r,
        child: Container(
          color: AmosColors.surfaceRaised,
          alignment: Alignment.center,
          child: glyph,
        ),
      ),
    );

    if (badge <= 0) return icon;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: icon),
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: AmosColors.primary,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AmosColors.background, width: 1.5),
              ),
              child: Text(
                badge > 99 ? '۹۹+' : Fmt.toFa(badge),
                style: AmosType.caption.copyWith(
                  color: AmosColors.textOnPrimary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Category rail
// ---------------------------------------------------------------------------

class _CategoryRail extends StatelessWidget {
  const _CategoryRail({
    required this.counts,
    required this.selected,
    required this.onSelected,
  });

  final Map<String, int> counts;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final active = AppCategory.all.where((c) => (counts[c.id] ?? 0) > 0);

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip(context, null, 'همه', total, Icons.apps),
          for (final c in active)
            _chip(context, c.id, c.fa, counts[c.id] ?? 0, c.icon),
        ],
      ),
    );
  }

  Widget _chip(
      BuildContext context, String? id, String label, int n, IconData icon) {
    final on = selected == id;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => onSelected(on && id != null ? null : id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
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
              Icon(icon,
                  size: 15,
                  color: on ? AmosColors.textOnPrimary : AmosColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: AmosType.caption.copyWith(
                  color: on ? AmosColors.textOnPrimary : AmosColors.textPrimary,
                  fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                Fmt.toFa(n),
                style: AmosType.caption.copyWith(
                  color: on
                      ? AmosColors.textOnPrimary.withOpacity(.8)
                      : AmosColors.textMuted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// "Most used" strip
// ---------------------------------------------------------------------------

class SuggestedStrip extends StatelessWidget {
  const SuggestedStrip({
    required this.apps,
    required this.prefs,
    required this.onLaunch,
  });

  final List<InstalledApp> apps;
  final LauncherPrefs prefs;
  final ValueChanged<InstalledApp> onLaunch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_outlined,
                  size: 14, color: AmosColors.primary),
              const SizedBox(width: 6),
              Text('پرکاربردترین',
                  style: AmosType.caption
                      .copyWith(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('بر اساس استفادهٔ شما', style: AmosType.caption),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: prefs.iconSize + 30,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: apps.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, i) {
              final app = apps[i];
              return InkWell(
                borderRadius: BorderRadius.circular(AmosRadius.md),
                onTap: () => onLaunch(app),
                child: SizedBox(
                  width: prefs.iconSize + 16,
                  child: Column(
                    children: [
                      AppIcon(
                        app: app,
                        size: prefs.iconSize,
                        shape: prefs.shape,
                        badge: 0,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        app.label,
                        style: AmosType.caption.copyWith(fontSize: 10),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// A–Z rail
// ---------------------------------------------------------------------------

class _AlphabetRail extends StatelessWidget {
  const _AlphabetRail({required this.letters, required this.onTap});

  final List<String> letters;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (letters.length < 4) return const SizedBox.shrink();
    return SizedBox(
      width: 24,
      child: LayoutBuilder(
        builder: (context, c) {
          final step = c.maxHeight / letters.length;
          // Both a tap and a drag along the rail map y-position to a letter
          // using the *same* step, so the two gestures agree.
          void at(double y) {
            if (letters.isEmpty) return;
            final i = (y / step).floor().clamp(0, letters.length - 1);
            onTap(letters[i]);
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => at(d.localPosition.dy),
            onVerticalDragUpdate: (d) => at(d.localPosition.dy),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final ch in letters)
                  SizedBox(
                    height: step,
                    child: Center(
                      child: Text(
                        ch,
                        style: AmosType.caption.copyWith(
                          fontSize: 9.5,
                          color: AmosColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Long-press actions
// ---------------------------------------------------------------------------

class _MenuAction extends StatelessWidget {
  const _MenuAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AmosColors.error : AmosColors.textPrimary;
    return InkWell(
      borderRadius: BorderRadius.circular(AmosRadius.md),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 12),
            Text(label, style: AmosType.body.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

enum SortMode { name, packageName, category }

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.mode, required this.onChanged});

  final SortMode mode;
  final ValueChanged<SortMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<SortMode>(
      tooltip: 'مرتب‌سازی',
      icon: Icon(Icons.sort, size: 18, color: AmosColors.textSecondary),
      color: AmosColors.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AmosRadius.md),
        side: const BorderSide(color: AmosColors.borderStrong),
      ),
      onSelected: onChanged,
      itemBuilder: (_) => [
        _item(SortMode.name, 'نام', Icons.sort_by_alpha),
        _item(SortMode.category, 'دسته', Icons.category_outlined),
        _item(SortMode.packageName, 'شناسه بسته', Icons.inventory_2_outlined),
      ],
    );
  }

  PopupMenuItem<SortMode> _item(SortMode v, String label, IconData icon) =>
      PopupMenuItem(
        value: v,
        child: Row(
          children: [
            Icon(icon,
                size: 16,
                color:
                    mode == v ? AmosColors.primary : AmosColors.textSecondary),
            const SizedBox(width: 9),
            Text(label,
                style: AmosType.bodySmall.copyWith(
                  color: mode == v ? AmosColors.primary : AmosColors.textPrimary,
                  fontWeight: mode == v ? FontWeight.w700 : FontWeight.w400,
                )),
            if (mode == v) ...[
              const Spacer(),
              const Icon(Icons.check, size: 15, color: AmosColors.primary),
            ],
          ],
        ),
      );
}
