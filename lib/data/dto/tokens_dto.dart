import 'package:json_annotation/json_annotation.dart';

part 'tokens_dto.g.dart';

@JsonSerializable()
class TokensDto {
  const TokensDto(this.accessToken, this.refreshToken);
  final String accessToken;
  final String refreshToken;
  factory TokensDto.fromJson(Map<String, dynamic> json) =>
      _$TokensDtoFromJson(json);
  Map<String, dynamic> toJson() => _$TokensDtoToJson(this);
}
