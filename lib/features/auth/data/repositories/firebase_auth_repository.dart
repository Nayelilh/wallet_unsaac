import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../../domain/entities/auth_user.dart';
import '../../domain/failures/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import '../mappers/firebase_auth_error_mapper.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb.FirebaseAuth? auth})
      : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  @override
  AuthUser? get currentUser => _toAuthUser(_auth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.authStateChanges().map(_toAuthUser);

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) {
    return _authenticate(
      () => _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) {
    return _authenticate(
      () => _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();

  Future<AuthUser> _authenticate(
    Future<fb.UserCredential> Function() action,
  ) async {
    try {
      final credential = await action();
      final user = credential.user;
      if (user == null) {
        throw const UnknownAuthFailure('No se pudo obtener el usuario.');
      }
      return _toAuthUser(user)!;
    } on fb.FirebaseAuthException catch (e) {
      throw mapFirebaseAuthError(e);
    }
  }

  AuthUser? _toAuthUser(fb.User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }
}
