import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/export.dart';
import '../../../core/formatters.dart';
import '../../../core/secure_store.dart';
import '../../../core/theme.dart';
import '../../../core/launcher_prefs.dart';
import '../../../core/theme_style.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';
import 'server_connection_page.dart';

/// Settings: account, server connection, sync, appearance, notifications,
/// security, backup and about.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _pinSet = false;

  @override
  void initState() {
    super.initState();
    _refreshPin();
  }

  Future<void> _refreshPin() async {
    final v = await SecureStore.hasPin();
    if (mounted) setState(() => _pinSet = v);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).data.launcherPrefs;
    final scope = AppScope.of(context);
    final auth = scope.auth;
    final st = scope.sync.status;
    final user = auth.session?.username;
    final serverUrl = scope.api.endpoint ?? '';
    final hasServer = serverUrl.isNotEmpty;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('تنظیمات', style: AmosType.h1.copyWith(fontSize: 20)),
          const SizedBox(height: AmosSpacing.lg),

          // ------------------------------------------------ account
          _Group(
            title: 'حساب کاربری',
            icon: Icons.person_outline,
            children: [
              _Tile(
                icon: Icons.badge_outlined,
                title: user ?? 'مهمان (بدون ورود)',
                subtitle: hasServer ? serverHost(serverUrl) : 'بدون سرور',
                trailing: hasServer
                    ? StatusPill('متصل', color: AmosColors.success, filled: true)
                    : StatusPill('آفلاین', color: AmosColors.warning),
              ),
              if (user != null)
                _Tile(
                  icon: Icons.logout,
                  title: 'خروج از حساب',
                  subtitle: 'توکن‌ها از حافظه امن پاک می‌شوند',
                  danger: true,
                  onTap: () async {
                    final ok = await confirmDestructive(
                      context,
                      title: 'خروج از حساب',
                      message: 'از حساب خارج می‌شوید؟ داده‌های محلی باقی می‌مانند.',
                      confirmLabel: 'خروج',
                    );
                    if (ok && context.mounted) {
                      await auth.logout();
                      if (context.mounted) {
                        showAmosSnack(context, 'از حساب خارج شدید');
                      }
                    }
                  },
                ),
            ],
          ),

          // ------------------------------------------- server connection
          _Group(
            title: 'اتصال سرور (Google Apps Script)',
            icon: Icons.dns_outlined,
            children: [
              _Tile(
                icon: Icons.cloud_outlined,
                title: 'صفحه اتصال سرور',
                subtitle: hasServer
                    ? 'Web App تنظیم شده · ${st.serverReachable ? 'در دسترس' : 'در دسترس نبود'}'
                    : 'Web App هنوز تنظیم نشده است',
                onTap: () => Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                      builder: (_) => const ServerConnectionPage()),
                ),
              ),
              _Tile(
                icon: Icons.sync,
                title: 'وضعیت همگام‌سازی',
                subtitle: _syncSubtitle(st, scope.sync.autoSync),
                trailing: st.busy
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : StatusPill(
                        st.pendingCount > 0
                            ? '${Fmt.toFa(st.pendingCount)} در صف'
                            : 'همگام',
                        color: st.pendingCount > 0
                            ? AmosColors.warning
                            : AmosColors.success,
                      ),
              ),
              _Tile(
                icon: Icons.autorenew,
                title: 'همگام‌سازی خودکار',
                subtitle: scope.sync.autoSync
                    ? 'هر ۵ دقیقه هنگام باز بودن اپ'
                    : 'غیرفعال — فقط همگام‌سازی دستی',
                trailing: Switch(
                  value: scope.sync.autoSync,
                  onChanged: (v) => scope.sync.setAutoSync(v),
                ),
              ),
              _Tile(
                icon: Icons.cloud_sync_outlined,
                title: 'همگام‌سازی دستی',
                subtitle: st.lastSyncAt == null
                    ? 'هرگز همگام نشده'
                    : 'آخرین بار: ${Fmt.dateTime(st.lastSyncAt!)}',
                onTap: st.busy
                    ? null
                    : () async {
                        final s = await scope.sync.sync(manual: true);
                        if (context.mounted) {
                          if (s.serverReachable) {
                            showAmosSnack(context,
                                'همگام‌سازی انجام شد (${Fmt.toFa(s.pendingCount)} در صف)');
                          } else {
                            showAmosSnack(
                                context,
                                s.lastError ?? 'اتصال برقرار نشد',
                                error: true);
                          }
                        }
                      },
              ),
            ],
          ),

          // ------------------------------------------- appearance
          _Group(
            title: 'ظاهر',
            icon: Icons.palette_outlined,
            children: [
              _Tile(
                icon: Icons.style_outlined,
                title: 'استایل ظاهری',
                subtitle:
                    '${scope.data.themeStyle.fa} — ${scope.data.themeStyle.blurb}',
                trailing: const Icon(Icons.chevron_left,
                    size: 18, color: AmosColors.textMuted),
                onTap: () => _pickThemeStyle(context, scope),
              ),
              const _Tile(
                icon: Icons.dark_mode_outlined,
                title: 'تم تیره',
                subtitle: 'AMIR OS فقط با پالت تیره صنعتی عرضه می‌شود',
                trailing: StatusPill('فعال', color: AmosColors.primary, filled: true),
              ),
              const _Tile(
                icon: Icons.format_size,
                title: 'اندازه فونت',
                subtitle: 'پیش‌فرض (سیستمی)',
                trailing: Icon(Icons.chevron_left,
                    size: 18, color: AmosColors.textMuted),
              ),
              _Tile(
                icon: Icons.translate,
                title: 'زبان',
                subtitle: 'فارسی — زبان پیش‌فرض رابط',
                trailing: StatusPill('فارسی'),
              ),
            ],
          ),

          // ------------------------------------------------ launcher
          _Group(
            title: 'لانچر',
            icon: Icons.grid_view_outlined,
            children: [
              _SliderTile(
                icon: Icons.view_column_outlined,
                title: 'ستون‌های کشوی برنامه‌ها',
                value: prefs.gridCols.toDouble(),
                min: 3,
                max: 8,
                divisions: 5,
                label: '${Fmt.toFa(prefs.gridCols)} ستون',
                onChanged: (v) => scope.data.setLauncherPrefs(
                    prefs.copyWith(gridCols: v.round())),
              ),
              _SliderTile(
                icon: Icons.crop_square,
                title: 'اندازهٔ آیکون',
                value: prefs.iconSize,
                min: 32,
                max: 72,
                divisions: 10,
                label: '${Fmt.toFa(prefs.iconSize.round())} پیکسل',
                onChanged: (v) => scope.data.setLauncherPrefs(
                    prefs.copyWith(iconSize: v)),
              ),
              _MenuTile(
                icon: Icons.category_outlined,
                title: 'شکل آیکون',
                value: prefs.shape.fa,
                options: [
                  for (final sh in AmosIconShape.values) (sh.name, sh.fa),
                ],
                onSelected: (id) => scope.data.setLauncherPrefs(
                    prefs.copyWith(shape: AmosIconShape.fromId(id))),
              ),
              _SwitchTile(
                icon: Icons.auto_awesome_outlined,
                title: 'نوار پرکاربردترین‌ها',
                subtitle: 'بر اساس استفادهٔ واقعی شما، روی صفحهٔ خانه و کشو',
                value: prefs.showSuggestions,
                onChanged: (v) => scope.data
                    .setLauncherPrefs(prefs.copyWith(showSuggestions: v)),
              ),
              _SwitchTile(
                icon: Icons.sort_by_alpha,
                title: 'دسته‌بندی هوشمند',
                subtitle: 'گروه‌بندی برنامه‌ها به‌جای فهرست یکدست',
                value: prefs.categorize,
                onChanged: (v) =>
                    scope.data.setLauncherPrefs(prefs.copyWith(categorize: v)),
              ),
              _SwitchTile(
                icon: Icons.drag_indicator,
                title: 'فهرست الفبا',
                subtitle: 'نوار کنار کشو برای پرش سریع',
                value: prefs.showAlphabetIndex,
                onChanged: (v) => scope.data
                    .setLauncherPrefs(prefs.copyWith(showAlphabetIndex: v)),
              ),
              _SwitchTile(
                icon: Icons.swipe_up,
                title: 'بالا کشیدن → کشوی برنامه‌ها',
                subtitle: 'حرکت رو به بالا روی صفحهٔ خانه',
                value: prefs.swipeUpOpensDrawer,
                onChanged: (v) => scope.data
                    .setLauncherPrefs(prefs.copyWith(swipeUpOpensDrawer: v)),
              ),
              _SwitchTile(
                icon: Icons.notifications_active_outlined,
                title: 'نشانگر اعلان روی آیکون',
                subtitle: 'تعداد خوانده‌نشده‌ها، فقط از اعلان‌های داخل‌برنامه‌ای',
                value: prefs.showBadges,
                onChanged: (v) =>
                    scope.data.setLauncherPrefs(prefs.copyWith(showBadges: v)),
              ),
            ],
          ),

          // ---------------------------------------- notifications
          _Group(
            title: 'اعلان‌ها',
            icon: Icons.notifications_outlined,
            children: [
              _Tile(
                icon: Icons.notifications_active_outlined,
                title: 'اعلان‌های درون‌برنامه‌ای',
                subtitle:
                    '${Fmt.toFa(scope.data.unreadNotifications)} خوانده‌نشده',
                onTap: () => openNotifications(context),
              ),
              _Tile(
                icon: Icons.alarm_outlined,
                title: 'یادآور سیستمی اندروید',
                subtitle:
                    'با ثبت ساعت اجرا برای کار/رویداد، آلارم واقعی Android تنظیم می‌شود',
                trailing: StatusPill('سیستمی', color: AmosColors.info),
              ),
            ],
          ),

          // ------------------------------------------- security
          _Group(
            title: 'امنیت',
            icon: Icons.security_outlined,
            children: [
              const _Tile(
                icon: Icons.lock_outline,
                title: 'ذخیره توکن‌ها',
                subtitle:
                    'اندروید: Keystore · ویندوز: DPAPI — هیچ توکنی در کد یا فایل ساده نیست',
                trailing: StatusPill('فعال', color: AmosColors.success, filled: true),
              ),
              _Tile(
                icon: Icons.password_outlined,
                title: 'قفل برنامه با رمز',
                subtitle: _pinSet
                    ? 'فعال است — هنگام باز شدن برنامه پرسیده می‌شود'
                    : 'هنگام باز شدن برنامه رمز بخواهید',
                trailing: _pinSet
                    ? const StatusPill('فعال',
                        color: AmosColors.success, filled: true)
                    : const StatusPill('غیرفعال'),
                onTap: () => _configurePin(context),
              ),
            ],
          ),

          // ------------------------------------------- backup
          _Group(
            title: 'پشتیبان‌گیری',
            icon: Icons.backup_outlined,
            children: [
              _Tile(
                icon: Icons.file_download_outlined,
                title: 'خروجی محلی (JSON)',
                subtitle: 'همه داده‌ها را در یک فایل ذخیره کنید',
                onTap: () => _exportJson(context),
              ),
              _Tile(
                icon: Icons.file_upload_outlined,
                title: 'بازیابی از فایل',
                subtitle: 'آخرین خروجی‌های JSON را بخوانید و بازگردانید',
                onTap: () => _restoreJson(context),
              ),
            ],
          ),

          // ------------------------------------------- about
          _Group(
            title: 'درباره',
            icon: Icons.info_outline,
            children: [
              const _Tile(
                icon: Icons.apps,
                title: 'AMIR OS',
                subtitle:
                    'نسخه ۱٫۰ رسمی · لوکال‌فیرست · بدون تبلیغات · بدون ردیابی',
                trailing: StatusPill('پایدار', color: AmosColors.success),
              ),
              _Tile(
                icon: Icons.storage_outlined,
                title: 'دیتابیس محلی',
                subtitle: 'SQLite · ${Fmt.toFa(scope.data.tasks.length)} کار · '
                    '${Fmt.toFa(scope.data.notes.length)} یادداشت · '
                    '${Fmt.toFa(scope.data.transactions.length)} تراکنش',
              ),
              const _Tile(
                icon: Icons.cloud_off_outlined,
                title: 'آب‌وهوا',
                subtitle:
                    'غیرفعال — نیازمند کلید API (بدون داده جعلی نمایش داده می‌شود)',
                badge: 'نیازمند کلید',
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _syncSubtitle(dynamic st, bool auto) {
    if (st.busy) return 'در حال همگام‌سازی…';
    if (st.pendingCount > 0) {
      return '${Fmt.toFa(st.pendingCount)} تغییر در انتظار ارسال';
    }
    if (st.lastSyncAt != null) {
      return 'آخرین: ${Fmt.dateTime(st.lastSyncAt!)}';
    }
    return auto ? 'خودکار فعال' : 'همگام‌سازی دستی';
  }

  /// Lists the JSON exports on disk and restores the one picked.
  Future<void> _restoreJson(BuildContext context) async {
    final files = await listExportFiles();
    if (!context.mounted) return;
    if (files.isEmpty) {
      showAmosSnack(context, 'هنوز خروجی‌ای ذخیره نشده است', error: true);
      return;
    }

    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(AmosSpacing.lg),
              child: Text('انتخاب پشتیبان', style: AmosType.h3),
            ),
            for (final f in files.take(12))
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(
                  f.split(RegExp(r'[/\\]')).last,
                  style: AmosType.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  DateTime.tryParse(
                            RegExp(r'(\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2})')
                                .firstMatch(f)
                                ?.group(1)
                                ?.replaceAll('-', ':').replaceAll('T', ' ') ??
                            '',
                          )?.toLocal().toString() ??
                      f,
                  style: AmosType.caption,
                ),
                onTap: () => Navigator.pop(ctx, f),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !context.mounted) return;

    final ok = await confirmDestructive(
      context,
      title: 'بازیابی پشتیبان',
      message:
          'داده‌های فایل انتخاب‌شده روی دیتابیس فعلی نوشته می‌شوند. '
          'رکوردهای موجود با همان شناسه به‌روزرسانی می‌شوند. ادامه می‌دهید؟',
      confirmLabel: 'بازیابی',
    );
    if (!ok || !context.mounted) return;

    try {
      final payload = await readExportFile(picked);
      final scope = AppScope.read(context);
      const tables = <String, String>{
        'projects': 'projects',
        'tasks': 'tasks',
        'notes': 'notes',
        'events': 'events',
        'accounts': 'accounts',
        'transactions': 'transactions',
        'contacts': 'contacts',
      };
      var count = 0;
      final db = scope.repos.db;
      for (final entry in tables.entries) {
        final rows = payload[entry.key];
        if (rows is! List) continue;
        for (final r in rows) {
          if (r is! Map) continue;
          final row = Map<String, Object?>.from(r);
          final id = row['id'];
          if (id is! String || id.isEmpty) continue;
          db.upsert(entry.value, row);
          db.enqueue(entry.value, id, 'upsert',
              payload: _encode(row));
          count++;
        }
      }
      scope.data.reloadAll();
      if (context.mounted) {
        showAmosSnack(context,
            '${Fmt.toFa(count)} رکورد بازیابی شد');
      }
    } catch (e) {
      if (context.mounted) {
        showAmosSnack(context, 'خطا در بازیابی: $e', error: true);
      }
    }
  }

  /// Set, change or remove the app lock PIN.
  Future<void> _configurePin(BuildContext context) async {
    final ctrl = TextEditingController();
    var error = '';

    Future<String?> ask(String title, String hint) async {
      return showDialog<String>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: Text(title, style: AmosType.h3),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(hint, style: AmosType.bodySmall),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  style: AmosType.h2.copyWith(letterSpacing: 6),
                  decoration: InputDecoration(
                    hintText: '••••',
                    errorText: error.isEmpty ? null : error,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('انصراف'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, ctrl.text),
                child: const Text('ادامه'),
              ),
            ],
          ),
        ),
      );
    }

    if (_pinSet) {
      final current = await ask('رمز فعلی را وارد کنید',
          'برای تغییر یا حذف قفل، ابتدا رمز فعلی لازم است.');
      if (current == null || !context.mounted) return;
      if (!await SecureStore.verifyPin(current)) {
        showAmosSnack(context, 'رمز نادرست است', error: true);
        return;
      }

      final choice = await showModalBottomSheet<int>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.password_outlined),
                title: const Text('تغییر رمز'),
                onTap: () => Navigator.pop(ctx, 1),
              ),
              ListTile(
                leading: const Icon(Icons.lock_open_outlined),
                title: const Text('حذف قفل'),
                onTap: () => Navigator.pop(ctx, 2),
              ),
            ],
          ),
        ),
      );
      if (choice == null || !context.mounted) return;
      if (choice == 2) {
        await SecureStore.clearPin();
        await _refreshPin();
        if (context.mounted) showAmosSnack(context, 'قفل برنامه حذف شد');
        return;
      }
      ctrl.clear();
      error = '';
    }

    final first = await ask(
        _pinSet ? 'رمز جدید' : 'ایجاد رمز قفل',
        'چهار رقم یا بیشتر. این رمز فقط روی همین دستگاه نگه داشته می‌شود.');
    if (first == null || !context.mounted) return;
    if (first.length < 4) {
      showAmosSnack(context, 'رمز باید دست‌کم ۴ رقم باشد', error: true);
      return;
    }
    ctrl.clear();
    final again = await ask('تکرار رمز', 'برای اطمینان، دوباره وارد کنید.');
    if (again == null || !context.mounted) return;
    if (again != first) {
      showAmosSnack(context, 'رمزها یکسان نیستند', error: true);
      return;
    }
    await SecureStore.setPin(first);
    await _refreshPin();
    if (context.mounted) showAmosSnack(context, 'قفل برنامه فعال شد');
  }

  static String _encode(Map<String, Object?> row) => jsonEncode(row);

  /// Shows the ten switchable visual styles and applies the chosen one.
  Future<void> _pickThemeStyle(BuildContext context, AppScope scope) async {
    final selected = scope.data.themeStyle;
    final picked = await showModalBottomSheet<AmosThemeStyle>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .82,
          ),
          decoration: BoxDecoration(
            color: AmosColors.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(AmosRadius.xl)),
            border: const Border(top: BorderSide(color: AmosGlass.edgeStrong)),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AmosSpacing.lg, AmosSpacing.lg,
                AmosSpacing.lg, AmosSpacing.xl),
            shrinkWrap: true,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('استایل ظاهری',
                        style: AmosType.h2.copyWith(fontSize: 17)),
                  ),
                  Text(
                    '${Fmt.toFa(AmosThemeStyle.values.length)} استایل',
                    style: AmosType.caption,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'سطح‌ها، گوشه‌ها، کادرها و عمق بر اساس انتخاب بازطراحی '
                'می‌شوند؛ رنگ و تایپوگرافی ثابت می‌مانند.',
                style: AmosType.bodySmall,
              ),
              const SizedBox(height: AmosSpacing.lg),
              for (final style in AmosThemeStyle.values)
                _StyleOption(
                  style: style,
                  selected: style == selected,
                  onTap: () => Navigator.of(sheetContext).pop(style),
                ),
            ],
          ),
        );
      },
    );
    if (picked != null) scope.data.setThemeStyle(picked);
  }

  Future<void> _exportJson(BuildContext context) async {
    try {
      final scope = AppScope.read(context);
      final db = scope.repos;
      final payload = <String, Object?>{
        'exportedAt': nowIso(),
        'schemaVersion': 1,
        'projects': [for (final p in db.projects()) p.toRow()],
        'tasks': [for (final t in db.tasks()) t.toRow()],
        'notes': [for (final n in db.notes()) n.toRow()],
        'events': [for (final e in db.events()) e.toRow()],
        'accounts': [for (final a in db.accounts()) a.toRow()],
        'transactions': [for (final t in db.transactions()) t.toRow()],
        'contacts': [for (final c in db.contacts()) c.toRow()],
      };
      final file = await writeExportFile(payload);
      if (context.mounted) {
        showAmosSnack(context, 'خروجی ذخیره شد: $file');
      }
    } catch (e) {
      if (context.mounted) {
        showAmosSnack(context, 'خطا در خروجی: $e', error: true);
      }
    }
  }
}

String serverHost(String url) {
  try {
    return Uri.parse(url).host;
  } catch (_) {
    return url;
  }
}

// ------------------------------------------------------------- widgets

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AmosSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title, icon: icon),
          Container(
            decoration: AmosGlass.box(radius: AmosRadius.md),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const Divider(indent: 50, endIndent: 14),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: danger ? AmosColors.error : AmosColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AmosType.bodySmall.copyWith(
                          color: danger
                              ? AmosColors.error
                              : AmosColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 6),
                      StatusPill(badge!, color: AmosColors.warning),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: AmosType.caption, maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ] else if (onTap != null)
            const Icon(Icons.chevron_left,
                size: 18, color: AmosColors.textMuted),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

/// One row in the style picker: a live sample of the surface it will produce.
class _StyleOption extends StatelessWidget {
  const _StyleOption({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final AmosThemeStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = tokensFor(style);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AmosRadius.md),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected
                  ? AmosColors.primary.withOpacity(.10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AmosRadius.md),
              border: Border.all(
                color: selected ? AmosColors.primary : AmosColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // A real sample of the surface, not a swatch of colour — the
                // whole point of these styles is how they treat depth.
                Container(
                  width: 56,
                  height: 56,
                  decoration: t.decoration(radius: t.radiusMd, strong: true),
                  child: Center(
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AmosColors.primary,
                        borderRadius:
                            BorderRadius.circular(t.radiusSm.clamp(0, 12).toDouble()),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              style.fa,
                              style: AmosType.body.copyWith(
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? AmosColors.primary
                                    : AmosColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(style.en, style: AmosType.caption),
                          const SizedBox(width: 8),
                          if (selected)
                            const Icon(Icons.check_circle,
                                size: 17, color: AmosColors.primary)
                          else
                            const Icon(Icons.radio_button_unchecked,
                                size: 17, color: AmosColors.textMuted),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(style.blurb, style: AmosType.caption),
                    ],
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

// ------------------------------------------------------ launcher controls

/// A labelled slider row — the right control when the value is a quantity
/// (columns, pixels) rather than a choice.
class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.label,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String label;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AmosColors.textSecondary),
              const SizedBox(width: 11),
              Expanded(
                child: Text(title, style: AmosType.body),
              ),
              Text(label,
                  style: AmosType.caption
                      .copyWith(color: AmosColors.primary)),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// A switch row — for the booleans.
class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AmosColors.textSecondary),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AmosType.body),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!, style: AmosType.caption),
                  ],
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: AmosColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

/// A row that opens a small option list — for icon shape and anything else
/// with a handful of named answers.
class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  final IconData icon;
  final String title;
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showModalBottomSheet<String>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (sheet) => Container(
            decoration: BoxDecoration(
              color: AmosColors.surface,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AmosRadius.xl)),
              border:
                  const Border(top: BorderSide(color: AmosGlass.edgeStrong)),
            ),
            padding: const EdgeInsets.fromLTRB(
                AmosSpacing.lg, AmosSpacing.lg, AmosSpacing.lg, AmosSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title,
                    style: AmosType.h2.copyWith(fontSize: 16)),
                const SizedBox(height: 8),
                for (final (id, label) in options)
                  InkWell(
                    borderRadius: BorderRadius.circular(AmosRadius.md),
                    onTap: () => Navigator.pop(sheet, id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(label, style: AmosType.body),
                          ),
                          if (id == value)
                            const Icon(Icons.check,
                                size: 17, color: AmosColors.primary),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
        if (picked != null) onSelected(picked);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AmosColors.textSecondary),
            const SizedBox(width: 11),
            Expanded(child: Text(title, style: AmosType.body)),
            Text(value,
                style: AmosType.caption.copyWith(color: AmosColors.primary)),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_left,
                size: 18, color: AmosColors.textMuted),
          ],
        ),
      ),
    );
  }
}
