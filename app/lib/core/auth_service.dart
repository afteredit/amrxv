import 'dart:convert';

import '../core/secure_store.dart';
import '../data/api_client.dart';
import '../data/database.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class SessionInfo {
  SessionInfo({
    required this.username,
    required this.accessToken,
    this.refreshToken,
    this.expiresAt,
    this.deviceId = '',
  });

  final String username;
  final String accessToken;
  final String? refreshToken;
  final DateTime? expiresAt;
  final String deviceId;

  bool get expired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  /// True when the token is missing or within 60s of expiry.
  bool get needsRefresh =>
      expiresAt == null || DateTime.now().isAfter(expiresAt!.subtract(const Duration(seconds: 60)));
}

/// Login / device registration / token refresh against the Apps Script API.
class AuthService {
  AuthService(this._api, this._db);

  final ApiClient _api;
  final AppDatabase _db;

  SessionInfo? _session;

  SessionInfo? get session => _session;

  bool get isAuthenticated => _session != null;

  /// Rebuilds the in-memory session from the secure store (called at boot).
  Future<bool> restore() async {
    if (!await SecureStore.hasSession()) return false;
    final access = await SecureStore.accessToken();
    final refresh = await SecureStore.refreshToken();
    final expires = await SecureStore.tokenExpiry();
    final user = await SecureStore.username() ?? '';
    final deviceId = await SecureStore.deviceId();
    if (access == null) return false;
    _session = SessionInfo(
      username: user,
      accessToken: access,
      refreshToken: refresh,
      expiresAt: expires,
      deviceId: deviceId,
    );
    return true;
  }

  /// Full login: register/confirm the device, then store the issued tokens.
  Future<SessionInfo> login({
    required String serverUrl,
    required String username,
    required String password,
    required String deviceName,
    required String platform,
  }) async {
    _api.endpoint = serverUrl.trim();
    final deviceId = await SecureStore.deviceId();

    final result = await _api.call(
      'login',
      withAuth: false,
      payload: {
        'username': username.trim(),
        'password': password,
        'deviceId': deviceId,
        'deviceName': deviceName,
        'platform': platform,
      },
    );

    if (!result.success) {
      final err = result.error;
      if (err != null && (err.code == 'invalid_credentials' || err.code == 'unauthorized')) {
        throw AuthException('نام کاربری یا رمز عبور نادرست است');
      }
      throw AuthException(err?.message ?? 'ورود ناموفق بود؛ دوباره تلاش کنید');
    }

    final data = result.data;
    if (data is! Map<String, Object?>) {
      throw AuthException('پاسخ نامعتبر از سرور');
    }

    final access = data['accessToken'] as String?;
    if (access == null || access.isEmpty) {
      throw AuthException('سرور توکن دسترسی صادر نکرد');
    }
    final refresh = data['refreshToken'] as String?;
    final expiresMs = data['expiresIn'] is num ? (data['expiresIn'] as num).toInt() : 3600;
    final expiresAt = DateTime.now().add(Duration(seconds: expiresMs));

    await SecureStore.saveSession(
      accessToken: access,
      refreshToken: refresh,
      expiresAt: expiresAt,
      username: username.trim(),
    );
    _session = SessionInfo(
      username: username.trim(),
      accessToken: access,
      refreshToken: refresh,
      expiresAt: expiresAt,
      deviceId: deviceId,
    );
    _db.setSyncState('server_url', serverUrl.trim());
    _db.setSyncState('last_login_at', DateTime.now().toUtc().toIso8601String());
    return _session!;
  }

  /// Refreshes the access token using the stored refresh token.
  Future<bool> refresh() async {
    final refresh = await SecureStore.refreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    final result = await _api.call(
      'refresh',
      withAuth: false,
      payload: {
        'refreshToken': refresh,
        'deviceId': await SecureStore.deviceId(),
      },
    );
    if (!result.success) return false;
    final data = result.data;
    if (data is! Map<String, Object?>) return false;
    final access = data['accessToken'] as String?;
    if (access == null || access.isEmpty) return false;
    final expiresMs = data['expiresIn'] is num ? (data['expiresIn'] as num).toInt() : 3600;
    final expiresAt = DateTime.now().add(Duration(seconds: expiresMs));
    await SecureStore.saveSession(
      accessToken: access,
      expiresAt: expiresAt,
    );
    _session = SessionInfo(
      username: _session?.username ?? (await SecureStore.username()) ?? '',
      accessToken: access,
      refreshToken: data['refreshToken'] as String? ?? refresh,
      expiresAt: expiresAt,
      deviceId: _session?.deviceId ?? await SecureStore.deviceId(),
    );
    return true;
  }

  /// Ensures a valid access token; returns false when re-login is required.
  Future<bool> ensureValid() async {
    if (_session == null) {
      if (!await restore()) return false;
    }
    final s = _session!;
    if (!s.needsRefresh) return true;
    return refresh();
  }

  /// Revokes the refresh token server-side and wipes local credentials.
  Future<void> logout({bool revokeRemote = true}) async {
    if (revokeRemote && _session != null) {
      try {
        await _api.call('logout', payload: {
          'refreshToken': await SecureStore.refreshToken(),
          'deviceId': await SecureStore.deviceId(),
        });
      } catch (_) {
        // Best effort — local logout must still succeed offline.
      }
    }
    await SecureStore.clear();
    _session = null;
    _db.setSyncState('last_login_at', '');
  }

  /// Stores the endpoint without logging in (so the app can ping it).
  void setEndpoint(String url) {
    _api.endpoint = url.trim();
    _db.setSyncState('server_url', url.trim());
  }

  String get storedEndpoint => _db.getSyncState('server_url');

  /// Diagnostic ping used by the Server Connection page.
  Future<({bool ok, String message, String serverTime})> ping() async {
    final result = await _api.call('ping', withAuth: false, payload: {});
    if (result.success) {
      final data = result.data;
      final ts = data is Map<String, Object?> ? (data['serverTimestamp'] as String? ?? '') : '';
      return (ok: true, message: 'اتصال برقرار است', serverTime: ts);
    }
    return (
      ok: false,
      message: result.error?.message ?? 'اتصال برقرار نشد',
      serverTime: '',
    );
  }

  /// Serializes session info for diagnostics (never includes tokens).
  String describe() {
    final s = _session;
    if (s == null) return jsonEncode({'authenticated': false});
    return jsonEncode({
      'authenticated': true,
      'username': s.username,
      'expiresAt': s.expiresAt?.toIso8601String(),
      'deviceId': s.deviceId,
    });
  }
}
