import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/auth_repository.dart';
import 'auth_state.dart';

@injectable
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState.restoring()) {
    _subscription = _repository.changes.listen(_update);
  }
  final AuthRepository _repository;
  late final StreamSubscription<String?> _subscription;

  void _update(String? login) {
    if (isClosed) return;
    emit(
      login == null ? const AuthState.signedOut() : AuthState.signedIn(login),
    );
  }

  Future<void> restore() async {
    try {
      await _repository.restore();
      _update(_repository.login);
    } catch (_) {
      _error('Не удалось восстановить сессию');
    }
  }

  void _error(String message) {
    if (!isClosed) emit(AuthState.signedOut(error: message));
  }

  void resetError() => emit(const AuthState.signedOut());

  Future<void> submit(
    String login,
    String password, {
    required bool register,
  }) async {
    if (state is! AuthSignedOut || (state as AuthSignedOut).busy) return;
    final name = login.trim();
    if (!RegExp(r'^[a-zA-Z0-9_.-]{3,32}$').hasMatch(name) ||
        password.length < 8 ||
        password.length > 128) {
      _error('Проверьте логин и длину пароля');
      return;
    }
    emit(const AuthState.signedOut(busy: true));
    try {
      await _repository.signIn(name, password, register: register);
    } on AuthFailure catch (e) {
      _error(switch (e) {
        AuthFailure.invalidCredentials => 'Неверный логин или пароль',
        AuthFailure.taken => 'Этот логин уже занят',
        AuthFailure.busy => 'Сервер занят. Попробуйте через минуту',
        AuthFailure.unavailable => 'Не удалось подключиться к серверу',
      });
    } catch (_) {
      _error('Не удалось сохранить сессию на устройстве');
    }
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {
      _error('Не удалось удалить сохранённую сессию');
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
