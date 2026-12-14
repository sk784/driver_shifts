import 'package:json_annotation/json_annotation.dart';

part 'auth_request_dto.g.dart';

@JsonSerializable(createFactory: false)
class AuthRequestDto {
  const AuthRequestDto(this.login, this.password);
  final String login;
  final String password;
  Map<String, dynamic> toJson() => _$AuthRequestDtoToJson(this);
}

@JsonSerializable(createFactory: false)
class RefreshTokenDto {
  const RefreshTokenDto(this.refreshToken);
  final String refreshToken;
  Map<String, dynamic> toJson() => _$RefreshTokenDtoToJson(this);
}
