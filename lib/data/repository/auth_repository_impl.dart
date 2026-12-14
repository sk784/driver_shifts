import 'dart:async';

import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/auth_repository.dart';
import '../dto/auth_request_dto.dart';
import '../dto/tokens_dto.dart';
import '../local/token_storage.dart';
import '../remote/auth_api.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._auth, this._storage);
  final AuthApi _auth;
  final TokenStorage _storage;
  TokensDto? _tokens;

  final _changes = StreamController<String?>.broadcast();
  @override
  Stream<String?> get changes => _changes.stream;
  String? _login;
  @override
  String? get login => _login;
  @override
  String? get accessToken => _tokens?.accessToken;
  @override
  int get generation => _generation;
  @override
  bool get closing => _closing;

  void _setLogin(String? next) {
    if (_login == next) return;
    _login = next;
    _changes.add(next);
  }

  @override
  @disposeMethod
  Future<void> dispose() => _changes.close();

  Future<void>? _refreshing;
  int _generation = 0;
  bool _closing = false;

  @override
  Future<void> restore() async {
    final stored = await _storage.read();
    _tokens = stored?.tokens;
    _setLogin(stored?.login);
  }

  @override
  Future<void> signIn(
    String login,
    String password, {
    required bool register,
  }) async {
    final request = AuthRequestDto(login, password);
    try {
      final tokens = await (register
          ? _auth.register(request)
          : _auth.login(request));
      await _save(login, tokens);
    } on DioException catch (e) {
      throw switch (e.response?.statusCode) {
        401 => AuthFailure.invalidCredentials,
        409 => AuthFailure.taken,
        429 => AuthFailure.busy,
        _ => AuthFailure.unavailable,
      };
    }
  }

  Future<void> _save(String login, TokensDto tokens) async {
    await _storage.write(login, tokens);
    _tokens = tokens;
    _setLogin(login);
  }

  Future<void> _clear() async {
    _generation++;
    _tokens = null;
    _setLogin(null);
    await _storage.clear();
  }

  @override
  Future<void> logout() async {
    if (_closing) return;
    _closing = true;
    final String? token;
    try {
      try {
        await _refreshing;
      } on DioException {
        // The previous refresh token may still be valid.
      }
      token = _tokens?.refreshToken;
      await _clear();
    } finally {
      _closing = false;
    }
    if (token == null) return;
    try {
      await _auth.logout(RefreshTokenDto(token));
    } on DioException {
      // Local logout remains available offline.
    }
  }

  @override
  Future<void> refresh() => _refreshing ??= _renew();

  Future<void> _renew() async {
    try {
      final tokens = await _auth.refresh(
        RefreshTokenDto(_tokens!.refreshToken),
      );
      await _save(_login!, tokens);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) await _clear();
      rethrow;
    } finally {
      _refreshing = null;
    }
  }
}
