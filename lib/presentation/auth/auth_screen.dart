import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_cubit.dart';
import 'auth_state.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen(this.state, {super.key});
  final AuthSignedOut state;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final login = TextEditingController();
  final password = TextEditingController();
  bool register = false, hidden = true;

  @override
  void dispose() {
    login.dispose();
    password.dispose();
    super.dispose();
  }

  void submit() => context.read<AuthCubit>().submit(
    login.text,
    password.text,
    register: register,
  );

  @override
  Widget build(BuildContext context) {
    final busy = widget.state.busy;
    final error = widget.state.error;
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
                      error,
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
                            context.read<AuthCubit>().resetError();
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
