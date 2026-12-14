enum AuthFailure implements Exception {
  invalidCredentials,
  taken,
  busy,
  unavailable,
}

abstract interface class AuthRepository {
  String? get login;
  Stream<String?> get changes;
  String? get accessToken;
  int get generation;
  bool get closing;
  Future<void> restore();
  Future<void> signIn(String login, String password, {required bool register});
  Future<void> refresh();
  Future<void> logout();
  Future<void> dispose();
}
