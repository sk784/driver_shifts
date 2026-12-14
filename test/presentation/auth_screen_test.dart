import 'package:dio/dio.dart';
import 'package:driver_shifts/data/session.dart';
import 'package:driver_shifts/injectable/injectable.dart';
import 'package:driver_shifts/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  testWidgets('registration, diary, logout and login', (tester) async {
    await initializeDateFormatting('ru');
    FlutterSecureStorage.setMockInitialValues({});
    configureDependencies();
    addTearDown(() => getIt.reset());
    final api = getIt<Dio>();
    final auth = Dio();
    final paths = <String>[];
    auth.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          paths.add(options.path);
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{
                'accessToken': 'access',
                'refreshToken': 'refresh',
              },
            ),
          );
        },
      ),
    );
    getIt.registerSingleton(Session(api, auth: auth));
    api.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.headers['Authorization'], 'Bearer access');
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: 200,
              data: options.path == '/days'
                  ? {'days': []}
                  : {
                      'date': options.path.split('/').last,
                      'trips': [],
                      'summary': {
                        'tripsCount': 0,
                        'revenue': 0,
                        'commission': 0,
                        'net': 0,
                        'cash': {'count': 0, 'revenue': 0},
                        'card': {'count': 0, 'revenue': 0},
                      },
                    },
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(const DriverShiftsApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Создать аккаунт'));
    await tester.pumpAndSettle();
    for (final button in ['Зарегистрироваться', 'Войти']) {
      await tester.enterText(find.byType(TextField).first, 'alice');
      await tester.enterText(find.byType(TextField).last, 'password');
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(find.text('Поездка'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();
      expect(find.text('Войти'), findsOneWidget);
    }
    expect(paths, [
      '/auth/register',
      '/auth/logout',
      '/auth/login',
      '/auth/logout',
    ]);
  });
}
