import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../dto/tokens_dto.dart';

class TokenStorage {
  TokenStorage(String baseUrl) : _key = 'driver.session.$baseUrl';
  final String _key;
  static const _storage = FlutterSecureStorage();

  Future<({String login, TokensDto tokens})?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return (login: map['login'] as String, tokens: TokensDto.fromJson(map));
  }

  Future<void> write(String login, TokensDto tokens) => _storage.write(
    key: _key,
    value: jsonEncode({'login': login, ...tokens.toJson()}),
  );

  Future<void> clear() => _storage.delete(key: _key);
}
