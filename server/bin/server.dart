import 'dart:io';

import 'package:driver_shifts_server/driver_shifts_server.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;

Future<void> main() async {
  final env = Platform.environment;
  final port = int.tryParse(env['PORT'] ?? '') ?? 8080;
  final api = AuthApi(Directory(env['DATA_DIR'] ?? '.data/drivers'));
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(cors())
      .addHandler(api.handle);

  final server = await io.serve(handler, InternetAddress.anyIPv4, port);
  print('Сервер: http://localhost:${server.port}');
}
