import 'dart:async';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  AuthUser? _current;
  final _controller = StreamController<AuthUser?>.broadcast();

  AuthFailure? nextFailure;
  AuthUser? nextUser;

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    if (nextFailure != null) throw nextFailure!;
    final user = nextUser ?? AuthUser(uid: 'u1', email: email);
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    if (nextFailure != null) throw nextFailure!;
    final user = nextUser ?? AuthUser(uid: 'u1', email: email);
    _current = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    _controller.add(null);
  }
}
