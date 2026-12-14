import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'data/session.dart';
import 'injectable/injectable.dart';
import 'presentation/auth_screen.dart';
import 'presentation/day/day_screen.dart';
import 'utils/colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'ru';
  await initializeDateFormatting('ru');
  configureDependencies();
  final session = Session(getIt<Dio>());
  getIt.registerSingleton(session);
  try {
    await session.restore();
  } catch (_) {
    debugPrint("Не удалось восстановить сессию");
  }
  runApp(const DriverShiftsApp());
}

class DriverShiftsApp extends StatelessWidget {
  const DriverShiftsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: getIt<Session>(),
      builder: (context, login, _) => MaterialApp(
        key: ValueKey(login),
        title: 'Дневник смен',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: kColorPrimary),
        ),
        home: login == null ? AuthScreen(getIt<Session>()) : const DayScreen(),
      ),
    );
  }
}
