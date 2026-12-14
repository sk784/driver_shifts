import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Session extends ValueNotifier<String?> {
  Session(this._api, {Dio? auth})
    : _auth = auth ?? Dio(_api.options.copyWith()),
      super(null) {
    _api.interceptors.add(
      InterceptorsWrapper(onRequest: _authorize, onError: _retry),
    );
  }

  final Dio _api;
  final Dio _auth;
  static const _storage = FlutterSecureStorage();
  String get _key => 'driver.session.${_api.options.baseUrl}';
  String? _access;
  String? _refresh;
  Future<void>? _refreshing;
  int _generation = 0;
  bool _closing = false;

  Future<void> restore() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return;
    final map = jsonDecode(raw) as Map;
    _access = map['accessToken'] as String;
    _refresh = map['refreshToken'] as String;
    value = map['login'] as String;
  }

  Future<void> signIn(
    String login,
    String password, {
    required bool register,
  }) async {
    final response = await _auth.post<Map>(
      register ? '/auth/register' : '/auth/login',
      data: {'login': login, 'password': password},
    );
    await _save(login, response.data!);
  }

  Future<void> _save(String login, Map tokens) async {
    final access = tokens['accessToken'] as String;
    final refresh = tokens['refreshToken'] as String;
    await _storage.write(
      key: _key,
      value: jsonEncode({
        'login': login,
        'accessToken': access,
        'refreshToken': refresh,
      }),
    );
    _access = access;
    _refresh = refresh;
    value = login;
  }

  Future<void> _clear() async {
    _generation++;
    _access = null;
    _refresh = null;
    value = null;
    await _storage.delete(key: _key);
  }

  Future<void> logout() async {
    if (_closing) return;
    _closing = true;
    try {
      try {
        await _refreshing;
      } on DioException {
        /* Try revocation even after a network error. */
      }
      final token = _refresh;
      await _clear();
      if (token != null) {
        try {
          await _auth.post<void>('/auth/logout', data: {'refreshToken': token});
        } on DioException {
          // Local logout remains available offline.
        }
      }
    } finally {
      _closing = false;
    }
  }

  void _authorize(RequestOptions request, RequestInterceptorHandler handler) {
    final generation = request.extra.putIfAbsent('session', () => _generation);
    if (_access == null ||
        generation != _generation ||
        request.uri.origin != Uri.parse(_api.options.baseUrl).origin) {
      handler.reject(
        DioException(requestOptions: request, type: DioExceptionType.cancel),
      );
      return;
    }
    request.headers['Authorization'] = 'Bearer $_access';
    handler.next(request);
  }

  Future<void> _renew() async {
    try {
      final response = await _auth.post<Map>(
        '/auth/refresh',
        data: {'refreshToken': _refresh},
      );
      await _save(value!, response.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) await _clear();
      rethrow;
    } finally {
      _refreshing = null;
    }
  }

  Future<void> _retry(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final request = error.requestOptions;
    if (error.response?.statusCode != 401 ||
        _closing ||
        request.extra['session'] != _generation ||
        request.extra['retry'] == true) {
      handler.next(error);
      return;
    }
    try {
      // Late 401 responses may already have a newer access token available.
      if (request.headers['Authorization'] == 'Bearer $_access') {
        await (_refreshing ??= _renew());
      }
      request.extra['retry'] = true;
      handler.resolve(await _api.fetch<dynamic>(request));
    } on DioException catch (e) {
      handler.next(e);
    } catch (_) {
      handler.next(error);
    }
  }
}
