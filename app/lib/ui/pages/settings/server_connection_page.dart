import 'package:flutter/material.dart';

import '../../../core/formatters.dart';
import '../../../core/secure_store.dart';
import '../../../core/theme.dart';
import '../../../core/theme_style.dart';
import '../../../state/app_scope.dart';
import '../shell_helpers.dart';
import '../../widgets/common.dart';

/// Server Connection settings: Web App URL, credentials, ping, device info,
/// login/logout and manual sync — exactly the required "Server Connection
/// Settings Page".
class ServerConnectionPage extends StatefulWidget {
  const ServerConnectionPage({super.key});

  @override
  State<ServerConnectionPage> createState() => _ServerConnectionPageState();
}

class _ServerConnectionPageState extends State<ServerConnectionPage> {
  final _formKey = GlobalKey<FormState>();
  late final _url = TextEditingController();
  late final _user = TextEditingController();
  late final _pass = TextEditingController();
  late final _device = TextEditingController();

  bool _busy = false;
  bool _pinging = false;
  String? _pingMessage;
  bool _pingOk = false;
  String? _error;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final scope = AppScope.read(context);
    _url.text = scope.api.endpoint ?? '';
    _device.text = defaultDeviceName();
  }

  @override
  void dispose() {
    _url.dispose();
    _user.dispose();
    _pass.dispose();
    _device.dispose();
    super.dispose();
  }

  String defaultDeviceName() => 'AMIR OS Device';

  Future<void> _ping() async {
    final scope = AppScope.read(context);
    final url = _url.text.trim();
    if (url.isEmpty) {
      setState(() {
        _pingOk = false;
        _pingMessage = 'ابتدا آدرس وب‌اپ را وارد کنید';
      });
      return;
    }
    setState(() {
      _pinging = true;
      _pingMessage = null;
    });
    scope.api.endpoint = url;
    final r = await scope.auth.ping();
    if (!mounted) return;
    setState(() {
      _pinging = false;
      _pingOk = r.ok;
      _pingMessage = r.serverTime.isEmpty
          ? r.message
          : '${r.message} · ساعت سرور: ${r.serverTime}';
    });
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final scope = AppScope.read(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await scope.auth.login(
        serverUrl: _url.text.trim(),
        username: _user.text.trim(),
        password: _pass.text,
        deviceName: _device.text.trim().isEmpty
            ? defaultDeviceName()
            : _device.text.trim(),
        platform: Theme.of(context).platform.name,
      );
      await scope.sync.sync(manual: true);
      if (!mounted) return;
      setState(() => _busy = false);
      showAmosSnack(context, 'ورود موفق؛ دستگاه ثبت شد');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _logout() async {
    final scope = AppScope.read(context);
    setState(() => _busy = true);
    await scope.auth.logout();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _pass.clear();
    });
    showAmosSnack(context, 'خروج انجام شد');
  }

  Future<void> _syncNow() async {
    final scope = AppScope.read(context);
    setState(() => _busy = true);
    final st = await scope.sync.sync(manual: true);
    if (!mounted) return;
    setState(() => _busy = false);
    if (st.serverReachable) {
      showAmosSnack(
          context, 'همگام‌سازی انجام شد (${Fmt.toFa(st.pendingCount)} در صف)');
    } else {
      showAmosSnack(context, st.lastError ?? 'اتصال برقرار نشد', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final auth = scope.auth;
    final st = scope.sync.status;
    final loggedIn = auth.isAuthenticated;

    return Scaffold(
      backgroundColor: AmosStyleScope.tokens.scaffold,
      appBar: AppBar(
        title: Text('اتصال سرور',
            style: AmosType.h3.copyWith(fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: PageBody(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ------------------------------------------------ status
              Container(
                padding: const EdgeInsets.all(AmosSpacing.lg),
                decoration: BoxDecoration(
                  color: AmosColors.surface,
                  borderRadius: BorderRadius.circular(AmosRadius.md),
                  border: Border(
                    top: BorderSide(
                      color: loggedIn
                          ? AmosColors.success.withOpacity(.5)
                          : AmosColors.border,
                    ),
                    bottom: BorderSide(
                      color: loggedIn
                          ? AmosColors.success.withOpacity(.5)
                          : AmosColors.border,
                    ),
                    left: BorderSide(
                      color: loggedIn
                          ? AmosColors.success.withOpacity(.5)
                          : AmosColors.border,
                    ),
                    right: BorderSide(
                      color: loggedIn
                          ? AmosColors.success
                          : AmosColors.warning,
                      width: 3,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      loggedIn ? Icons.cloud_done : Icons.cloud_off,
                      color: loggedIn
                          ? AmosColors.success
                          : AmosColors.warning,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loggedIn
                                ? 'متصل به سرور'
                                : 'اتصال برقرار نیست',
                            style: AmosType.h3,
                          ),
                          Text(
                            loggedIn
                                ? 'کاربر: ${auth.session?.username ?? ''}'
                                : 'برای فعال‌شدن همگام‌سازی، وارد حساب شوید',
                            style: AmosType.caption,
                          ),
                        ],
                      ),
                    ),
                    if (st.pendingCount > 0)
                      StatusPill('${Fmt.toFa(st.pendingCount)} در صف',
                          color: AmosColors.warning, filled: true),
                  ],
                ),
              ),
              const SizedBox(height: AmosSpacing.lg),

              // ------------------------------------------------ form
              Text('آدرس وب‌اپ Apps Script', style: AmosType.caption),
              const SizedBox(height: 6),
              TextFormField(
                controller: _url,
                style: AmosType.body,
                keyboardType: TextInputType.url,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  hintText: 'https://script.google.com/macros/s/.../exec',
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'آدرس الزامی است';
                  final uri = Uri.tryParse(t);
                  if (uri == null || !uri.hasScheme || !uri.host.contains('.')) {
                    return 'آدرس نامعتبر است';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AmosSpacing.md),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pinging ? null : _ping,
                      icon: _pinging
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.wifi_tethering, size: 16),
                      label: const Text('تست اتصال'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _syncNow,
                      icon: const Icon(Icons.sync, size: 16),
                      label: const Text('همگام‌سازی'),
                    ),
                  ),
                ],
              ),
              if (_pingMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: (_pingOk ? AmosColors.success : AmosColors.error)
                        .withOpacity(.1),
                    borderRadius: BorderRadius.circular(AmosRadius.sm),
                    border: Border.all(
                        color: (_pingOk
                                ? AmosColors.success
                                : AmosColors.error)
                            .withOpacity(.5)),
                  ),
                  child: Text(
                    _pingMessage!,
                    style: AmosType.bodySmall.copyWith(
                        color: _pingOk
                            ? AmosColors.success
                            : AmosColors.error),
                  ),
                ),
              ],
              const SizedBox(height: AmosSpacing.xl),

              Text('ورود', style: AmosType.h3),
              const SizedBox(height: 4),
              Text(
                'رمز عبور فقط به سرور ارسال می‌شود و در هیچ‌جا ذخیره نمی‌گردد.',
                style: AmosType.caption,
              ),
              const SizedBox(height: AmosSpacing.md),

              TextFormField(
                controller: _user,
                style: AmosType.body,
                enabled: !loggedIn,
                autofillHints: const [AutofillHints.username],
                decoration: const InputDecoration(
                  labelText: 'نام کاربری',
                  prefixIcon: Icon(Icons.person_outline, size: 18),
                ),
                validator: loggedIn
                    ? null
                    : (v) => (v == null || v.trim().isEmpty)
                        ? 'نام کاربری الزامی است'
                        : null,
              ),
              const SizedBox(height: AmosSpacing.md),
              TextFormField(
                controller: _pass,
                style: AmosType.body,
                enabled: !loggedIn,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _login(),
                decoration: InputDecoration(
                  labelText: 'رمز عبور',
                  prefixIcon: const Icon(Icons.lock_outline, size: 18),
                  suffixIcon: IconButton(
                    icon: Icon(
                        _obscure ? Icons.visibility_off : Icons.visibility,
                        size: 18),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: loggedIn
                    ? null
                    : (v) => (v == null || v.isEmpty)
                        ? 'رمز عبور الزامی است'
                        : null,
              ),
              const SizedBox(height: AmosSpacing.md),
              TextFormField(
                controller: _device,
                style: AmosType.body,
                enabled: !loggedIn,
                decoration: const InputDecoration(
                  labelText: 'نام دستگاه',
                  prefixIcon: Icon(Icons.smartphone_outlined, size: 18),
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: AmosSpacing.md),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AmosColors.error.withOpacity(.1),
                    borderRadius: BorderRadius.circular(AmosRadius.sm),
                    border:
                        Border.all(color: AmosColors.error.withOpacity(.5)),
                  ),
                  child: Text(_error!,
                      style:
                          AmosType.bodySmall.copyWith(color: AmosColors.error)),
                ),
              ],
              const SizedBox(height: AmosSpacing.lg),
              if (loggedIn)
                OutlinedButton.icon(
                  onPressed: _busy ? null : _logout,
                  icon: const Icon(Icons.logout, size: 16),
                  label: const Text('خروج و لغو دسترسی'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AmosColors.error,
                    side: const BorderSide(color: AmosColors.error),
                  ),
                )
              else
                AmosButton(
                  label: 'ورود و ثبت دستگاه',
                  icon: Icons.login,
                  busy: _busy,
                  expanded: true,
                  onPressed: _login,
                ),

              const SizedBox(height: AmosSpacing.xl),

              // -------------------------------------------- diagnostics
              PanelCard(
                title: 'اطلاعات دستگاه و اتصال',
                icon: Icons.info_outline,
                child: FutureBuilder<String>(
                  future: _deviceId(),
                  builder: (context, snap) {
                    return Column(
                      children: [
                        DetailRow('Device ID', snap.data ?? '…',
                            icon: Icons.fingerprint),
                        DetailRow('نوع دستگاه', Theme.of(context).platform.name,
                            icon: Icons.devices_outlined),
                        DetailRow(
                          'آدرس سرور',
                          scope.api.endpoint?.isEmpty ?? true
                              ? 'تنظیم‌نشده'
                              : scope.api.endpoint!,
                          icon: Icons.dns_outlined,
                        ),
                        DetailRow(
                          'صف همگام‌سازی',
                          '${Fmt.toFa(st.pendingCount)} مورد',
                          icon: Icons.queue_outlined,
                        ),
                        DetailRow(
                          'آخرین همگام‌سازی',
                          st.lastSyncAt == null
                              ? 'هرگز'
                              : Fmt.dateTime(st.lastSyncAt!),
                          icon: Icons.history,
                        ),
                        DetailRow(
                          'وضعیت شبکه',
                          st.serverReachable ? 'در دسترس' : 'نامشخص/قطع',
                          icon: Icons.wifi,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AmosSpacing.lg),
              PanelCard(
                title: 'نکته‌های امنیتی',
                icon: Icons.shield_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bullet('هیچ توکن، رمز یا کلیدی در کد برنامه (APK/EXE) قرار ندارد.'),
                    _bullet('توکن دسترسی کوتاه‌مدت است و با refresh token تجدید می‌شود.'),
                    _bullet('در اندروید توکن‌ها در Keystore و در ویندوز با DPAPI رمزگذاری می‌شوند.'),
                    _bullet('با «خروج»، توکن refresh روی سرور باطل و روی دستگاه پاک می‌شود.'),
                    _bullet('بدون ورود، همگام‌سازی انجام نمی‌شود ولی کار با داده‌های محلی ادامه دارد.'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check, size: 14, color: AmosColors.success),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: AmosType.bodySmall)),
        ],
      ),
    );
  }

  Future<String> _deviceId() => SecureStore.deviceId();
}
