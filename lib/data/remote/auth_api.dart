import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../dto/auth_request_dto.dart';
import '../dto/tokens_dto.dart';

part 'auth_api.g.dart';

@RestApi()
abstract class AuthApi {
  factory AuthApi(Dio dio) = _AuthApi;

  @POST('/auth/login')
  Future<TokensDto> login(@Body() AuthRequestDto request);

  @POST('/auth/register')
  Future<TokensDto> register(@Body() AuthRequestDto request);

  @POST('/auth/refresh')
  Future<TokensDto> refresh(@Body() RefreshTokenDto request);

  @POST('/auth/logout')
  Future<void> logout(@Body() RefreshTokenDto request);
}
