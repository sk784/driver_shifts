import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../data/api_config.dart';
import '../data/remote/auth_interceptor.dart';
import '../data/local/token_storage.dart';
import '../data/remote/auth_api.dart';
import '../domain/repository/auth_repository.dart';

const authClient = 'auth';

@module
abstract class NetworkModule {
  Dio _client() => Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  // Login and refresh must never trigger the diary's 401 interceptor.
  @Named(authClient)
  @Singleton(dispose: closeClient)
  Dio get authDio => _client();

  @singleton
  AuthApi authApi(@Named(authClient) Dio auth) => AuthApi(auth);

  @singleton
  TokenStorage get storage => TokenStorage(ApiConfig.baseUrl);

  @Singleton(dispose: closeClient)
  Dio dio(AuthRepository repository) {
    final client = _client();
    client.interceptors.add(AuthInterceptor(client, repository));
    return client;
  }
}

void closeClient(Dio client) => client.close(force: true);
