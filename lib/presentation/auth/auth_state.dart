import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_state.freezed.dart';

@freezed
sealed class AuthState with _$AuthState {
  const factory AuthState.restoring() = AuthRestoring;
  const factory AuthState.signedOut({
    @Default(false) bool busy,
    String? error,
  }) = AuthSignedOut;
  const factory AuthState.signedIn(String login) = AuthSignedIn;
}
