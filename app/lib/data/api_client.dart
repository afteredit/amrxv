import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../core/secure_store.dart';

/// Wire-format constants agreed with the Apps Script backend.
class ApiContract {
  ApiContract._();

  static const int schemaVersion = 1;
  static const Duration requestTimeout = Duration(seconds: 30);
}

class ApiException implements Exception {
  ApiException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'ApiException($code): $message';
}

class ApiResult {
  ApiResult({required this.success, this.data, this.error});

  final bool success;
  final Object? data;
  final ApiError? error;

  factory ApiResult.fromJson(Map<String, Object?> json) {
    final err = json['error'];
    return ApiResult(
      success: json['success'] == true,
      data: json['data'],
      error: err is Map
          ? ApiError(
              code: err['code'] as String? ?? 'unknown',
              message: err['message'] as String? ?? '',
            )
          : (json['success'] == true
              ? null
              : ApiError(code: 'unknown', message: 'پاسخ نامعتبر سرور')),
    );
  }
}

class ApiError {
  ApiError({required this.code, required this.message});

  final String code;
  final String message;

  bool get isAuth => code == 'unauthorized' || code == 'token_expired';
  bool get isNetwork => code == 'network';
  bool get isRateLimited => code == 'rate_limited';
}

/// Thin client for the Google Apps Script Web App.
///
/// Request envelope: `{action, accessToken, deviceId, requestId, payload,
/// timestamp, schemaVersion}`.
/// Response envelope: `{success, data, error, serverTimestamp, schemaVersion}`.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    String? endpoint,
    Future<String?> Function()? readAccessToken,
    Future<String> Function()? readDeviceId,
  })  : _http = httpClient ?? http.Client(),
        _endpoint = endpoint,
        _readAccessToken = readAccessToken ?? SecureStore.accessToken,
        _readDeviceId = readDeviceId ?? SecureStore.deviceId;

  final http.Client _http;
  String? _endpoint;

  /// Indirection over the platform keystore so unit tests can inject fakes.
  final Future<String?> Function() _readAccessToken;
  final Future<String> Function() _readDeviceId;

  /// Base URL of the deployed Apps Script web app (`.../exec`).
  String? get endpoint => _endpoint ?? '';
  set endpoint(String? value) => _endpoint = value;

  bool get isConfigured =>
      _endpoint != null && _endpoint!.trim().isNotEmpty;

  static const _retryable = {'timeout', 'network', 'server_error', 'rate_limited'};

  /// Sends one request. Throws [ApiException] on transport failure; a
  /// non-2xx or `success:false` body is mapped onto `ApiResult.error`.
  Future<ApiResult> call(
    String action, {
    Object? payload,
    bool withAuth = true,
    Duration? timeout,
    int attempt = 0,
  }) async {
    final url = _endpoint?.trim();
    if (url == null || url.isEmpty) {
      throw ApiException('not_configured', 'آدرس وب‌اپ تنظیم نشده است');
    }

    final requestId = _requestId();
    final body = <String, Object?>{
      'action': action,
      'deviceId': await _readDeviceId(),
      'requestId': requestId,
      'payload': payload ?? <String, Object?>{},
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'schemaVersion': ApiContract.schemaVersion,
      if (withAuth) 'accessToken': await _readAccessToken(),
    };

    try {
      var resp = await _send(
        url: url,
        body: body,
        requestId: requestId,
        timeout: timeout ?? ApiContract.requestTimeout,
      );

      // Apps Script answers POST with a 302 to script.googleusercontent.com.
      // Some HTTP stacks rewrite that follow-up into a GET and drop the body.
      // If the result is not JSON, retry once as a GET with the envelope in
      // the query string (small payloads only).
      if (!_isJsonResponse(resp)) {
        final encoded = utf8.encode(jsonEncode(body)).length;
        if (encoded <= 1500) {
          final alt = await _send(
            url: url,
            body: body,
            requestId: requestId,
            timeout: timeout ?? ApiContract.requestTimeout,
            useGet: true,
          );
          if (_isJsonResponse(alt)) resp = alt;
        }
      }

      if (resp.statusCode == 429) {
        return _maybeRetry(
          action,
          payload: payload,
          withAuth: withAuth,
          timeout: timeout,
          attempt: attempt,
          error: ApiResult(
            success: false,
            error: ApiError(
              code: 'rate_limited',
              message: 'درخواست‌ها بیش از حد مجاز هستند؛ کمی بعد دوباره تلاش کنید',
            ),
          ),
        );
      }

      if (resp.statusCode >= 500) {
        return _maybeRetry(
          action,
          payload: payload,
          withAuth: withAuth,
          timeout: timeout,
          attempt: attempt,
          error: ApiResult(
            success: false,
            error: ApiError(
              code: 'server_error',
              message: 'خطای سرور (${resp.statusCode})؛ تلاش مجدد انجام می‌شود',
            ),
          ),
        );
      }

      Map<String, Object?> json_;
      try {
        final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
        if (decoded is! Map<String, Object?>) {
          throw const FormatException('envelope is not an object');
        }
        json_ = decoded;
      } on FormatException {
        return ApiResult(
          success: false,
          error: ApiError(
            code: 'bad_response',
            message: 'پاسخ نامعتبر از سرور (${resp.statusCode})',
          ),
        );
      }

      final result = ApiResult.fromJson(json_);
      if (!result.success && _retryable.contains(result.error?.code)) {
        return _maybeRetry(
          action,
          payload: payload,
          withAuth: withAuth,
          timeout: timeout,
          attempt: attempt,
          error: result,
        );
      }
      return result;
    } on TimeoutException {
      return _maybeRetry(
        action,
        payload: payload,
        withAuth: withAuth,
        timeout: timeout,
        attempt: attempt,
        error: ApiResult(
          success: false,
          error: ApiError(
            code: 'timeout',
            message: 'پاسخی از سرور نرسید (مهلت زمانی تمام شد)',
          ),
        ),
      );
    } on http.ClientException catch (e) {
      return _maybeRetry(
        action,
        payload: payload,
        withAuth: withAuth,
        timeout: timeout,
        attempt: attempt,
        error: ApiResult(
          success: false,
          error: ApiError(
            code: 'network',
            message: 'عدم دسترسی به شبکه: ${e.message}',
          ),
        ),
      );
    } on SocketException catch (e) {
      return _maybeRetry(
        action,
        payload: payload,
        withAuth: withAuth,
        timeout: timeout,
        attempt: attempt,
        error: ApiResult(
          success: false,
          error: ApiError(code: 'network', message: 'عدم دسترسی به شبکه: $e'),
        ),
      );
    } on HandshakeException catch (e) {
      return ApiResult(
        success: false,
        error: ApiError(code: 'network', message: 'خطای اتصال امن: $e'),
      );
    }
  }

  Future<http.Response> _send({
    required String url,
    required Map<String, Object?> body,
    required String requestId,
    required Duration timeout,
    bool useGet = false,
  }) async {
    final headers = {
      'x-amiros-request': requestId,
      'accept': 'application/json',
    };

    if (useGet) {
      final uri = Uri.parse(url).replace(queryParameters: {
        'action': body['action'] as String? ?? '',
        'deviceId': body['deviceId'] as String? ?? '',
        'requestId': requestId,
        'timestamp': body['timestamp'] as String? ?? '',
        'schemaVersion': '${body['schemaVersion']}',
        if (body['accessToken'] != null)
          'accessToken': body['accessToken'] as String,
        'payload': jsonEncode(body['payload'] ?? <String, Object?>{}),
      });
      return _http.get(uri, headers: headers).timeout(timeout);
    }

    return _http
        .post(
          Uri.parse(url),
          headers: {...headers, 'content-type': 'application/json; charset=utf-8'},
          body: jsonEncode(body),
        )
        .timeout(timeout);
  }

  bool _isJsonResponse(http.Response resp) {
    if (resp.bodyBytes.isEmpty) return false;
    final head = resp.bodyBytes.length > 1
        ? String.fromCharCodes(resp.bodyBytes.sublist(0, 1))
        : '';
    if (head != '{' && head != '[') {
      // Tolerate a UTF-8 BOM / leading whitespace.
      final text = utf8.decode(resp.bodyBytes, allowMalformed: true).trimLeft();
      return text.startsWith('{') || text.startsWith('[');
    }
    return true;
  }

  /// Exponential backoff with jitter, max 3 extra attempts.
  Future<ApiResult> _maybeRetry(
    String action, {
    Object? payload,
    required bool withAuth,
    Duration? timeout,
    required int attempt,
    required ApiResult error,
  }) async {
    if (attempt >= 3) return error;
    final base = 400 * (1 << attempt); // 400, 800, 1600 ms
    final jitter = Random().nextInt(250);
    await Future<void>.delayed(Duration(milliseconds: base + jitter));
    return call(
      action,
      payload: payload,
      withAuth: withAuth,
      timeout: timeout,
      attempt: attempt + 1,
    );
  }

  String _requestId() {
    final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final r = Random().nextInt(0x7fffffff).toRadixString(36);
    return '$t-$r';
  }

  void dispose() => _http.close();
}
