import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../data/session.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen(this.session, {super.key});
  final Session session;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final login = TextEditingController();
  final password = TextEditingController();
  bool register = false, busy = false, hidden = true;
  String? error;

  @override
  void dispose() {
    login.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    final name = login.text.trim();
    if (!RegExp(r'^[a-zA-Z0-9_.-]{3,32}$').hasMatch(name) ||
        password.text.length < 8 ||
        password.text.length > 128) {
      setState(() => error = 'Проверьте логин и длину пароля');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.session.signIn(name, password.text, register: register);
    } on DioException catch (e) {
      error = switch (e.response?.statusCode) {
        401 => 'Неверный логин или пароль',
        409 => 'Этот логин уже занят',
        429 => 'Сервер занят. Попробуйте через минуту',
        _ => 'Не удалось подключиться к серверу',
      };
    } catch (_) {
      error = 'Не удалось сохранить сессию на устройстве';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.local_taxi_outlined,
                    color: theme.colorScheme.primary,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Дневник смен',
                    style: theme.textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    register ? 'Регистрация' : 'Вход',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: login,
                    enabled: !busy,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Логин',
                      helperText: '3–32 символа · A–Z, a–z, 0–9, точка, _ и -',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: password,
                    enabled: !busy,
                    obscureText: hidden,
                    enableSuggestions: false,
                    autocorrect: false,
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(
                      labelText: 'Пароль',
                      helperText: 'От 8 до 128 символов',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: hidden ? 'Показать пароль' : 'Скрыть пароль',
                        onPressed: () => setState(() => hidden = !hidden),
                        icon: Icon(
                          hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(
                      busy
                          ? 'Подождите…'
                          : register
                          ? 'Зарегистрироваться'
                          : 'Войти',
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            register = !register;
                            error = null;
                            password.clear();
                          }),
                    child: Text(
                      register ? 'Уже есть аккаунт? Войти' : 'Создать аккаунт',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
