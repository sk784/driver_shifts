import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart';
import 'package:shelf/shelf.dart';
import 'package:sqlite3/sqlite3.dart';

import '../data/trips_file.dart';
import '../domain/trip_store.dart';
import 'trips_api.dart';

String _random() {
  final rng = Random.secure();
  return base64Url.encode(List.generate(32, (_) => rng.nextInt(256)));
}

String _digest(String value) => sha256.convert(utf8.encode(value)).toString();

Future<String> _hash(String password, String salt) => Isolate.run(() async {
  final key =
      await Argon2id(
        parallelism: 1,
        memory: 19456,
        iterations: 2,
        hashLength: 32,
      ).deriveKey(
        secretKey: SecretKey(utf8.encode(password)),
        nonce: base64Url.decode(salt),
      );
  return base64Url.encode(await key.extractBytes());
});

class AuthApi {
  AuthApi(this.directory, {this.now = DateTime.now}) {
    directory.createSync(recursive: true);
    db = sqlite3.open('${directory.path}/auth.sqlite');
    db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY, login TEXT UNIQUE NOT NULL, salt TEXT NOT NULL, hash TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS sessions (
        owner TEXT NOT NULL REFERENCES users(id), access TEXT UNIQUE NOT NULL,
        refresh TEXT PRIMARY KEY, expires INTEGER NOT NULL, deadline INTEGER NOT NULL
      );
    ''');
  }

  final Directory directory;
  final DateTime Function() now;
  late final Database db;
  final _handlers = <String, Handler>{};
  int _hashes = 0;

  Handler _diary(String owner) {
    final file = TripsFile(File('${directory.path}/$owner.json'));
    final store = TripStore();
    if (file.file.existsSync()) file.loadInto(store);
    return TripsApi(store, onChanged: (s) => file.save(s.all())).handler;
  }

  Future<Response> handle(Request request) async {
    final path = request.url.path;
    if (path == 'health' && request.method == 'GET') {
      return _json(200, {'status': 'ok'});
    }
    if (request.method == 'POST' &&
        const {
          'auth/login',
          'auth/register',
          'auth/logout',
          'auth/refresh',
        }.contains(path)) {
      final bytes = <int>[];
      await for (final chunk in request.read()) {
        if (bytes.length + chunk.length > 4096) return _json(413);
        bytes.addAll(chunk);
      }
      try {
        final body = jsonDecode(utf8.decode(bytes));
        if (body is! Map<String, dynamic>) return _json(400);
        if (path == 'auth/logout' || path == 'auth/refresh') {
          final token = body['refreshToken'];
          if (token is! String || token.isEmpty) return _json(400);
          return _exchange(_digest(token), logout: path == 'auth/logout');
        }
        return _authenticate(body, register: path == 'auth/register');
      } on FormatException {
        return _json(400);
      }
    }
    final header = request.headers['authorization'];
    if (header == null || !header.startsWith('Bearer ')) return _json(401);
    final rows = db.select(
      'SELECT owner FROM sessions WHERE access=? AND expires>?',
      [_digest(header.substring(7)), now().millisecondsSinceEpoch],
    );
    if (rows.isEmpty) return _json(401);
    final owner = rows.single['owner'] as String;
    final response = await _handlers.putIfAbsent(owner, () => _diary(owner))(
      request,
    );
    return response.change(headers: {'cache-control': 'private, no-store'});
  }

  Future<Response> _authenticate(
    Map<String, dynamic> body, {
    required bool register,
  }) async {
    final name = body['login'];
    final password = body['password'];
    if (name is! String ||
        password is! String ||
        password.length < 8 ||
        password.length > 128 ||
        !RegExp(r'^[a-zA-Z0-9_.-]{3,32}$').hasMatch(name.trim())) {
      return _json(400);
    }
    final login = name.trim().toLowerCase();
    final user = db.select('SELECT * FROM users WHERE login=?', [
      login,
    ]).firstOrNull;
    if (register && user != null) return _json(409);
    if (_hashes >= 4) return _json(429);
    final salt = user?['salt'] as String? ?? _random();
    final String hash;
    _hashes++;
    try {
      hash = await _hash(password, salt);
    } finally {
      _hashes--;
    }
    if (register) {
      final id = _random();
      db.execute(
        'INSERT INTO users VALUES(?,?,?,?) ON CONFLICT(login) DO NOTHING',
        [id, login, salt, hash],
      );
      if (db.updatedRows == 0) return _json(409);
      return _issue(id, 201);
    }
    if (user == null ||
        !constantTimeBytesEquality.equals(
          hash.codeUnits,
          (user['hash'] as String).codeUnits,
        )) {
      return _json(401);
    }
    return _issue(user['id'] as String, 200);
  }

  Response _exchange(String refresh, {required bool logout}) {
    if (logout) {
      db.execute('DELETE FROM sessions WHERE refresh=?', [refresh]);
      return _json(200);
    }
    final row = db.select(
      'SELECT owner FROM sessions WHERE refresh=? AND deadline>?',
      [refresh, now().millisecondsSinceEpoch],
    ).firstOrNull;
    if (row == null) return _json(401);
    return _issue(row['owner'] as String, 200, previous: refresh);
  }

  Response _issue(String owner, int status, {String? previous}) {
    final access = _random(), refresh = _random();
    final time = now();
    final values = [
      _digest(access),
      _digest(refresh),
      time.add(const Duration(minutes: 15)).millisecondsSinceEpoch,
      time.add(const Duration(days: 30)).millisecondsSinceEpoch,
    ];
    if (previous == null) {
      db.execute('DELETE FROM sessions WHERE deadline<=?', [
        time.millisecondsSinceEpoch,
      ]);
      db.execute(
        'INSERT INTO sessions(access,refresh,expires,deadline,owner) VALUES(?,?,?,?,?)',
        [...values, owner],
      );
    } else {
      db.execute(
        'UPDATE sessions SET access=?,refresh=?,expires=?,deadline=? WHERE refresh=?',
        [...values, previous],
      );
      if (db.updatedRows == 0) return _json(401);
    }
    return _json(status, {'accessToken': access, 'refreshToken': refresh});
  }

  Response _json(int status, [Object body = const {}]) => Response(
    status,
    body: jsonEncode(body),
    headers: {'content-type': 'application/json', 'cache-control': 'no-store'},
  );
}
