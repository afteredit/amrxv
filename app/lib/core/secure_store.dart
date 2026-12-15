import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the auth session (access + refresh tokens, device id) in the
/// platform keystore:
///
///  * Android  -> EncryptedSharedPreferences-backed Keystore
///  * Windows  -> DPAPI (CryptProtectData) via flutter_secure_storage_windows
///
/// No token is ever written to plain preferences or the database, and no
/// secret is compiled into either binary.
class SecureStore {
  SecureStore._();

  static const _kAccess = 'amir.access_token';
  static const _kRefresh = 'amir.refresh_token';
  static const _kExpiresAt = 'amir.token_expires_at';
  static const _kDeviceId = 'amir.device_id';
  static const _kUser = 'amir.username';

  // Android -> EncryptedSharedPreferences (Keystore-backed)
  // Windows -> DPAPI CryptProtectData (flutter_secure_storage_windows 9.x,
  //            verified in flutter_secure_storage_windows_ffi.dart)
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    wOptions: WindowsOptions(),
  );

  static Future<String?> accessToken() => _storage.read(key: _kAccess);
  static Future<String?> refreshToken() => _storage.read(key: _kRefresh);
  static Future<String?> username() => _storage.read(key: _kUser);

  static Future<DateTime?> tokenExpiry() async {
    final raw = await _storage.read(key: _kExpiresAt);
    if (raw == null) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  static Future<bool> hasSession() async {
    final token = await accessToken();
    return token != null && token.isNotEmpty;
  }

  static Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    DateTime? expiresAt,
    String? username,
  }) async {
    await _storage.write(key: _kAccess, value: accessToken);
    if (refreshToken != null) {
      await _storage.write(key: _kRefresh, value: refreshToken);
    }
    if (expiresAt != null) {
      await _storage.write(key: _kExpiresAt, value: expiresAt.toUtc().toIso8601String());
    }
    if (username != null) {
      await _storage.write(key: _kUser, value: username);
    }
  }

  // ----------------------------------------------------------- app lock

  static const _kPin = 'amir.app_pin';

  /// FNV-1a 64-bit of the PIN, hex encoded.
  ///
  /// This guards the UI on a device someone else is holding; it is not a
  /// credential and must never be treated as one. Kept dependency-free and
  /// deterministic so the same PIN always unlocks.
  static String hashPin(String pin) {
    var h = 0xcbf29ce484222325;
    final units = pin.codeUnits;
    for (final u in units) {
      h ^= u;
      h = (h * 0x100000001b3) & 0xffffffffffffffff;
    }
    return h.toRadixString(16).padLeft(16, '0');
  }

  static Future<bool> hasPin() async =>
      (await _storage.read(key: _kPin)) != null;

  static Future<bool> verifyPin(String pin) async =>
      (await _storage.read(key: _kPin)) == hashPin(pin);

  static Future<void> setPin(String pin) =>
      _storage.write(key: _kPin, value: hashPin(pin));

  static Future<void> clearPin() => _storage.delete(key: _kPin);

  static Future<void> clear() async {
    await _storage.delete(key: _kAccess);
    await _storage.delete(key: _kRefresh);
    await _storage.delete(key: _kExpiresAt);
    await _storage.delete(key: _kUser);
  }

  /// Stable per-install device identifier used by the backend to register
  /// devices and scope refresh tokens.
  static Future<String> deviceId() async {
    final existing = await _storage.read(key: _kDeviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = '${Platform.operatingSystem}-'
        '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-'
        '${base64Url.encode(List<int>.generate(12, (i) => i * 7 + 3))}'
            .replaceAll('=', '')
            .replaceAll('+', '-')
            .replaceAll('/', '');
    await _storage.write(key: _kDeviceId, value: id);
    return id;
  }
}
