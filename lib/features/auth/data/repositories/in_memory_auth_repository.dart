import 'dart:async';
import '../../domain/entities/auth_user.dart';
import '../../domain/failures/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';

class InMemoryAuthRepository implements AuthRepository {
  final Map<String, String> _accounts = {};
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    if (_accounts.containsKey(email)) {
      throw const EmailAlreadyInUseFailure();
    }
    _accounts[email] = password;
    final user = AuthUser(uid: 'local-${email.hashCode}', email: email);
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    if (_accounts[email] != password) {
      throw const InvalidCredentialsFailure();
    }
    final user = AuthUser(uid: 'local-${email.hashCode}', email: email);
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
