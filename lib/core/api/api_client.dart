import '../lang.dart';
import 'dart:async';

import 'package:dio/dio.dart';

import 'token_store.dart';

/// An error the UI can show as-is. [message] is already user-facing Bangla
/// (or the server's message).
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.isNetwork = false});
  final String message;
  final int? statusCode;
  final bool isNetwork;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// The server's `{ success, message, data, meta }` envelope.
class ApiResponse {
  const ApiResponse({required this.data, required this.message, required this.statusCode, this.meta = const {}, this.raw = const {}});
  final dynamic data;
  final String message;
  final int statusCode;
  final Map<String, dynamic> meta;
  final Map<String, dynamic> raw;
}

/// Dio wrapper that attaches the access token, refreshes it once on 401, and
/// turns every failure into an [ApiException].
class ApiClient {
  ApiClient({required String baseUrl, required this.tokens, Dio? dio, this.onSessionExpired})
      : dio = dio ??
            Dio(BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 20),
              headers: {'Accept': 'application/json'},
            )) {
    this.dio.interceptors.add(QueuedInterceptorsWrapper(
          onRequest: (options, handler) {
            final t = tokens.current;
            if (t != null && options.extra['auth'] != false) {
              options.headers['Authorization'] = 'Bearer ${t.accessToken}';
            }
            handler.next(options);
          },
        ));
  }

  final Dio dio;
  final TokenStore tokens;

  /// Called when the refresh token is no longer valid; the app signs out.
  void Function()? onSessionExpired;

  Completer<bool>? _refreshing;

  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get(path, queryParameters: _clean(query)));

  Future<ApiResponse> post(String path, {Object? body, Map<String, String>? headers, bool auth = true}) =>
      _send(() => dio.post(path, data: body ?? {}, options: Options(headers: headers, extra: {'auth': auth})));

  Future<ApiResponse> put(String path, {Object? body}) => _send(() => dio.put(path, data: body ?? {}));

  Future<ApiResponse> patch(String path, {Object? body}) => _send(() => dio.patch(path, data: body ?? {}));

  Future<ApiResponse> delete(String path, {Object? body}) => _send(() => dio.delete(path, data: body));

  Map<String, dynamic>? _clean(Map<String, dynamic>? q) => q == null ? null : (Map.of(q)..removeWhere((_, v) => v == null || v == ''));

  Future<ApiResponse> _send(Future<Response<dynamic>> Function() call, {bool retried = false}) async {
    try {
      final res = await call();
      return _parse(res);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final path = e.requestOptions.path;
      final isAuthCall = path.startsWith('/auth/') && !path.startsWith('/auth/change-password');
      if (status == 401 && !retried && !isAuthCall && tokens.current != null) {
        if (await _refresh()) return _send(call, retried: true);
        onSessionExpired?.call();
      }
      throw _toException(e);
    }
  }

  ApiResponse _parse(Response<dynamic> res) {
    final body = res.data is Map<String, dynamic> ? res.data as Map<String, dynamic> : <String, dynamic>{};
    return ApiResponse(
      data: body['data'],
      message: (body['message'] ?? '').toString(),
      statusCode: res.statusCode ?? 200,
      meta: body['meta'] is Map<String, dynamic> ? body['meta'] as Map<String, dynamic> : const {},
      raw: body,
    );
  }

  /// Single-flight refresh: concurrent 401s wait for one refresh call.
  Future<bool> _refresh() async {
    if (_refreshing != null) return _refreshing!.future;
    final completer = _refreshing = Completer<bool>();
    try {
      final current = tokens.current;
      if (current == null) {
        completer.complete(false);
        return false;
      }
      final res = await dio.post('/auth/refresh', data: {'refreshToken': current.refreshToken}, options: Options(extra: {'auth': false}));
      final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
      await tokens.save(Tokens(accessToken: data['accessToken'] as String, refreshToken: data['refreshToken'] as String));
      completer.complete(true);
      return true;
    } catch (_) {
      await tokens.clear();
      completer.complete(false);
      return false;
    } finally {
      _refreshing = null;
    }
  }

  static ApiException _toException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(tr('The server is not responding. Please try again shortly.', 'সার্ভার সাড়া দিচ্ছে না। একটু পরে আবার চেষ্টা করুন।'), isNetwork: true);
      case DioExceptionType.connectionError:
        return ApiException(tr('No internet connection. Connect and try again.', 'ইন্টারনেট সংযোগ নেই। সংযোগ চালু করে আবার চেষ্টা করুন।'), isNetwork: true);
      default:
        break;
    }
    final status = e.response?.statusCode;
    final data = e.response?.data;
    String? msg;
    if (data is Map && data['message'] is String) msg = data['message'] as String;
    if (status == 429) msg ??= tr('Too many attempts. Please try again later.', 'অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।');
    if (status != null && status >= 500) msg = tr('Something went wrong on the server. Please try again shortly.', 'সার্ভারে সমস্যা হয়েছে। একটু পরে আবার চেষ্টা করুন।');
    return ApiException(msg != null ? serverText(msg) : tr('Something went wrong. Please try again.', 'কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।'), statusCode: status);
  }
}
