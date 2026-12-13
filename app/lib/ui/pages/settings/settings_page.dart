import 'package:flutter/material.dart';

import '../../../core/export.dart';
import '../../../core/formatters.dart';
import '../../../core/theme.dart';
import '../../../data/models.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';
import 'server_connection_page.dart';

/// Settings: account, server connection, sync, appearance, notifications,
/// security, backup and about — with honest Phase 2 markers.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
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
                subtitle: 'فارسی (پیش‌فرض) · English در فاز ۲',
                trailing: StatusPill('فارسی'),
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
                subtitle: 'فاز ۲',
                badge: 'فاز ۲',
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
                subtitle: 'فاز ۲ (همگام‌سازی پشتیبان)',
                badge: 'فاز ۲',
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
                    'نسخه Phase 1 · لوکال‌فیرست · بدون تبلیغات · بدون ردیابی',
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
            decoration: BoxDecoration(
              color: AmosColors.surface,
              borderRadius: BorderRadius.circular(AmosRadius.md),
              border: Border.all(color: AmosColors.border),
            ),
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
