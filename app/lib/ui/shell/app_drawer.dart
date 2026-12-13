import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../widgets/common.dart';

/// Entry for one installed application reported by the platform channel.
class InstalledApp {
  const InstalledApp({
    required this.packageName,
    required this.label,
    this.iconPng,
    this.isLaunchable = true,
  });

  final String packageName;
  final String label;
  final Uint8List? iconPng;
  final bool isLaunchable;

  factory InstalledApp.fromMap(Map<String, Object?> m) => InstalledApp(
        packageName: (m['packageName'] as String?) ?? '',
        label: (m['label'] as String?) ?? '',
        iconPng: m['icon'] is String
            ? (m['icon'] as String).isEmpty
                ? null
                : _decode(m['icon'] as String)
            : null,
        isLaunchable: (m['launchable'] as bool?) ?? true,
      );

  static Uint8List? _decode(String b64) {
    try {
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }
}

/// Bridge to the Android platform channel that queries and launches real
/// installed applications. On Windows there is no equivalent API, so the
/// drawer honestly reports that.
class AppDrawerController {
  AppDrawerController._();

  static const MethodChannel _channel =
      MethodChannel('com.amiros.amir_os/apps');

  static Future<bool> get isSupported async {
    try {
      final r = await _channel.invokeMethod<bool>('isSupported');
      return r ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<List<InstalledApp>> loadApps() async {
    try {
      final r = await _channel.invokeMethod<List<Object?>>('getInstalledApps');
      if (r == null) return [];
      return r
          .whereType<Map<Object?, Object?>>()
          .map((e) => InstalledApp.fromMap(Map<String, Object?>.from(e)))
          .where((a) => a.packageName.isNotEmpty && a.label.isNotEmpty)
          .toList()
        ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    } on PlatformException {
      return [];
    } on MissingPluginException {
      return [];
    }
  }

  static Future<bool> launch(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>('launchApp', packageName) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> openHomeSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openHomeSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openDefaultLauncherSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openDefaultLauncherSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isDefaultLauncher() async {
    try {
      return await _channel.invokeMethod<bool>('isDefaultLauncher') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Icon cache so the drawer does not re-decode PNGs on every build.
  static final Map<String, Uint8List> iconCache = {};
}

/// The APPS drawer: queries, searches, sorts and launches the real installed
/// applications of the device.
class AppDrawerTab extends StatefulWidget {
  const AppDrawerTab({super.key});

  @override
  State<AppDrawerTab> createState() => _AppDrawerTabState();
}

class _AppDrawerTabState extends State<AppDrawerTab> {
  List<InstalledApp> _apps = [];
  List<InstalledApp> _visible = [];
  final _search = TextEditingController();
  String _query = '';
  SortMode _sort = SortMode.name;
  bool _loading = true;
  bool _supported = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() {
      if (_query != _search.text) {
        _query = _search.text;
        _apply();
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final supported = await AppDrawerController.isSupported();
    if (!supported) {
      if (mounted) {
        setState(() {
          _loading = false;
          _supported = false;
          _error = 'در این پلتفرم، فهرست برنامه‌های نصب‌شده در دسترس نیست.';
        });
      }
      return;
    }
    final apps = await AppDrawerController.loadApps();
    if (!mounted) return;
    setState(() {
      _apps = apps;
      _supported = true;
      _loading = false;
    });
    _apply();
  }

  void _apply() {
    final q = _query.trim().toLowerCase();
    var list = _apps.where((a) {
      if (q.isEmpty) return true;
      return a.label.toLowerCase().contains(q) ||
          a.packageName.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case SortMode.name:
        list.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
      case SortMode.packageName:
        list.sort((a, b) => a.packageName.compareTo(b.packageName));
    }
    if (mounted) setState(() => _visible = list);
  }

  Future<void> _launch(InstalledApp app) async {
    final ok = await AppDrawerController.launch(app.packageName);
    if (!ok && mounted) {
      showAmosSnack(context, 'اجرا نشد: ${app.label}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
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
          const SizedBox(height: 8),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        title: 'دسترسی به فهرست برنامه‌ها',
        message: _error!,
        actionLabel: 'تلاش مجدد',
        onAction: _load,
      );
    }
    if (_visible.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: 'برنامه‌ای پیدا نشد',
        message: 'برای «${_query.trim()}» برنامه نصب‌شده‌ای وجود ندارد.',
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 96,
        mainAxisSpacing: 14,
        crossAxisSpacing: 8,
        childAspectRatio: 0.82,
      ),
      itemCount: _visible.length,
      itemBuilder: (context, i) {
        final app = _visible[i];
        return InkWell(
          onTap: () => _launch(app),
          borderRadius: BorderRadius.circular(AmosRadius.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AmosColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(AmosRadius.md),
                  border: Border.all(color: AmosColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: app.iconPng != null
                    ? Image.memory(
                        app.iconPng!,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.apps,
                          color: AmosColors.textSecondary,
                        ),
                      )
                    : const Icon(Icons.apps, color: AmosColors.textSecondary),
              ),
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

enum SortMode { name, packageName }

class _SortMenu extends StatelessWidget {
  const _SortMenu({required this.mode, required this.onChanged});

  final SortMode mode;
  final ValueChanged<SortMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<SortMode>(
      tooltip: 'مرتب‌سازی',
      icon: const Icon(Icons.sort, size: 19, color: AmosColors.textSecondary),
      onSelected: onChanged,
      itemBuilder: (_) => const [
        PopupMenuItem(value: SortMode.name, child: Text('نام (الفبا)')),
        PopupMenuItem(
            value: SortMode.packageName, child: Text('نام بسته')),
      ],
    );
  }
}
