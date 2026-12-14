import 'package:dio/dio.dart';

import '../../domain/repository/auth_repository.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._api, this._repository);
  final Dio _api;
  final AuthRepository _repository;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final generation = options.extra.putIfAbsent(
      'session',
      () => _repository.generation,
    );
    if (_repository.accessToken == null ||
        generation != _repository.generation ||
        options.uri.origin != Uri.parse(_api.options.baseUrl).origin) {
      handler.reject(
        DioException(requestOptions: options, type: DioExceptionType.cancel),
      );
      return;
    }
    options.headers['Authorization'] = 'Bearer ${_repository.accessToken}';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        _repository.closing ||
        request.extra['session'] != _repository.generation ||
        request.extra['retry'] == true) {
      handler.next(err);
      return;
    }
    try {
      // Late 401 responses may already have a newer access token available.
      if (request.headers['Authorization'] ==
          'Bearer ${_repository.accessToken}') {
        await _repository.refresh();
      }
      request.extra['retry'] = true;
      handler.resolve(await _api.fetch<dynamic>(request));
    } on DioException catch (e) {
      handler.next(e);
    } catch (_) {
      handler.next(err);
    }
  }
}
