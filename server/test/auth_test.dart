import 'dart:convert';
import 'dart:io';

import 'package:driver_shifts_server/driver_shifts_server.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late AuthApi api;
  var clock = DateTime.utc(2026);
  AuthApi open() => AuthApi(dir, now: () => clock);
  setUp(() {
    dir = Directory.systemTemp.createTempSync();
    api = open();
  });
  tearDown(() {
    api.db.dispose();
    dir.deleteSync(recursive: true);
  });

  Future<Map> send(String path, int expected, {Map? data, Map? session}) async {
    final response = await api.handle(
      Request(
        data == null ? 'GET' : 'POST',
        Uri.parse('http://localhost/$path'),
        headers: {
          if (session != null)
            'Authorization': 'Bearer ${session["accessToken"]}',
        },
        body: data == null ? null : jsonEncode(data),
      ),
    );
    expect(response.statusCode, expected, reason: path);
    return jsonDecode(await response.readAsString()) as Map;
  }

  const a = {'login': 'alice', 'password': 'long password'};
  Future<Map> register() => send('auth/register', 201, data: a);
  test('public health, protected reads and writes', () async {
    await send('health', 200);
    await send('days', 401);
    await send('days/2026-10-01', 401, session: {'accessToken': 'fake'});
    await send('trips', 401, data: {});
    await send('auth/register', 400, data: {...a, 'password': '123'});
  });
  test('credentials, uniqueness and independent sessions', () async {
    final first = await register();
    await send('auth/register', 409, data: {...a, 'login': 'Alice'});
    await send('auth/login', 401, data: {...a, 'password': 'incorrect'});
    final second = await send('auth/login', 200, data: a);
    await send('auth/logout', 200, data: first);
    await send('days', 401, session: first);
    await send('auth/refresh', 401, data: first);
    await send('days', 200, session: second);
    expect(
      api.db.select('SELECT hash FROM users').single['hash'],
      isNot(a['password']),
    );
  });
  test('rotation invalidates both tokens and expires', () async {
    final first = await register();
    final next = await send('auth/refresh', 200, data: first);
    await send('days', 401, session: first);
    await send('auth/refresh', 401, data: first);
    await send('days', 200, session: next);
    clock = clock.add(const Duration(minutes: 15));
    await send('days', 401, session: next);
    final last = await send('auth/refresh', 200, data: next);
    clock = clock.add(const Duration(days: 30));
    await send('auth/refresh', 401, data: last);
  });
  test('same trip id, separate days and totals across restart', () async {
    final alice = await register();
    final bob = await send('auth/register', 201, data: {...a, 'login': 'bob'});
    const trip = {
      'id': 't1',
      'start': '2026-10-01T08:10:00+05:00',
      'end': '2026-10-01T08:32:00+05:00',
      'amount': 2400,
      'payment': 'card',
      'commission': 360,
    };
    await send('trips', 201, data: trip, session: alice);
    expect((await send('days', 200, session: bob))['days'], isEmpty);
    expect(
      (await send('days/2026-10-01', 200, session: bob))['trips'],
      isEmpty,
    );
    await send('trips', 201, data: {...trip, 'amount': 500}, session: bob);
    api.db.dispose();
    api = open();
    for (final (session, amount) in [(alice, 2400), (bob, 500)]) {
      final report = await send('days/2026-10-01', 200, session: session);
      expect(report['trips'].single['amount'], amount);
      expect(report['summary']['revenue'], amount);
    }
  });
}
