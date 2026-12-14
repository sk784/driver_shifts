import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:driver_shifts/data/session.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer server;
  late Dio api;
  late Session session;
  int refreshes = 0;
  bool revoked = false;
  String? logoutToken;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    api = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
    session = Session(api);
    refreshes = 0;
    revoked = false;
    logoutToken = null;
    server.listen((request) async {
      final response = request.response;
      response.headers.contentType = ContentType.json;
      final body = await utf8.decoder.bind(request).join();
      switch (request.uri.path) {
        case '/auth/login':
          response.write(
            jsonEncode({'accessToken': 'expired', 'refreshToken': 'first'}),
          );
        case '/auth/refresh':
          refreshes++;
          expect(jsonDecode(body)['refreshToken'], 'first');
          await Future<void>.delayed(const Duration(milliseconds: 30));
          if (revoked) response.statusCode = 401;
          response.write(
            jsonEncode({'accessToken': 'fresh', 'refreshToken': 'second'}),
          );
        case '/auth/logout':
          logoutToken = jsonDecode(body)['refreshToken'] as String;
          response.write('{}');
        default:
          if (request.headers.value('authorization') != 'Bearer fresh') {
            response.statusCode = 401;
          }
          response.write(body.isEmpty ? '{}' : body);
      }
      await response.close();
    });
    await session.signIn('alice', 'password', register: false);
  });
  tearDown(() async {
    api.close(force: true);
    await server.close(force: true);
  });
  test('parallel 401 responses share refresh and preserve POST body', () async {
    final results = await Future.wait([
      api.get<Map>('/days'),
      api.post<Map>('/trips', data: {'id': 'example'}),
    ]);
    expect(results.last.data, {'id': 'example'});
    expect(refreshes, 1);
    final newApi = Dio(api.options);
    final restored = Session(newApi);
    await restored.restore();
    expect(restored.value, 'alice');
    await newApi.get<Map>('/days');
    expect(refreshes, 1);
    await restored.logout();
    expect(logoutToken, 'second');
    await restored.restore();
    expect(restored.value, isNull);
    newApi.close();
  });
  test('rejected refresh clears the session', () async {
    revoked = true;
    await expectLater(api.get<Map>('/days'), throwsA(isA<DioException>()));
    expect(refreshes, 1);
    await session.restore();
    expect(session.value, isNull);
  });
}
