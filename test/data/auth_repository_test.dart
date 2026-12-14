import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:driver_shifts/data/remote/auth_interceptor.dart';
import 'package:driver_shifts/data/local/token_storage.dart';
import 'package:driver_shifts/data/remote/auth_api.dart';
import 'package:driver_shifts/data/repository/auth_repository_impl.dart';
import 'package:driver_shifts/presentation/auth/auth_cubit.dart';
import 'package:driver_shifts/presentation/auth/auth_state.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer server;
  late Dio api;
  late AuthRepositoryImpl session;
  int refreshes = 0;
  bool revoked = false;
  String? logoutToken;

  AuthRepositoryImpl attach(Dio client) {
    final auth = Dio(client.options.copyWith());
    final session = AuthRepositoryImpl(
      AuthApi(auth),
      TokenStorage(auth.options.baseUrl),
    );
    client.interceptors.add(AuthInterceptor(client, session));
    addTearDown(() async {
      auth.close(force: true);
      await session.dispose();
    });
    return session;
  }

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    api = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
    session = attach(api);
    refreshes = 0;
    revoked = false;
    logoutToken = null;
    server.listen((request) async {
      final response = request.response;
      response.headers.contentType = ContentType.json;
      final body = await utf8.decoder.bind(request).join();
      switch (request.uri.path) {
        case '/auth/login':
          if (jsonDecode(body)['password'] == 'incorrect') {
            response.statusCode = 401;
            response.write('{}');
            break;
          }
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
    final restored = attach(newApi);
    await restored.restore();
    expect(restored.login, 'alice');
    await newApi.get<Map>('/days');
    expect(refreshes, 1);
    await restored.logout();
    expect(logoutToken, 'second');
    await restored.restore();
    expect(restored.login, isNull);
    newApi.close();
  });
  test('rejected refresh clears the session', () async {
    final cubit = AuthCubit(session);
    addTearDown(cubit.close);
    await cubit.restore();
    expect(cubit.state, const AuthState.signedIn('alice'));
    final expired = expectLater(
      cubit.stream,
      emits(const AuthState.signedOut()),
    );
    revoked = true;
    await expectLater(api.get<Map>('/days'), throwsA(isA<DioException>()));
    expect(refreshes, 1);
    await expired;
    await session.restore();
    expect(session.login, isNull);
  });

  test('a different origin never receives credentials', () async {
    await expectLater(
      api.get('http://localhost:${server.port}/days'),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    expect(refreshes, 0);
  });

  test('a previous account request cannot be replayed after login', () async {
    final request = (await api.get('/days')).requestOptions;
    await session.logout();
    await session.signIn('bob', 'password', register: false);
    await expectLater(
      api.fetch<dynamic>(request),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    expect(refreshes, 1);
  });

  test('restores the original secure storage format', () async {
    FlutterSecureStorage.setMockInitialValues({
      'driver.session.${api.options.baseUrl}':
          '{"login":"legacy","accessToken":"fresh","refreshToken":"second"}',
    });
    final cubit = AuthCubit(session);
    addTearDown(cubit.close);
    await cubit.restore();
    expect(cubit.state, const AuthState.signedIn('legacy'));
    await api.get('/days');
    expect(refreshes, 0);
  });
  test('invalid credentials return the form to an editable state', () async {
    await session.logout();
    final cubit = AuthCubit(session);
    addTearDown(cubit.close);
    await cubit.restore();
    await cubit.submit('alice', 'incorrect', register: false);
    expect(
      cubit.state,
      const AuthState.signedOut(error: 'Неверный логин или пароль'),
    );
  });
}
