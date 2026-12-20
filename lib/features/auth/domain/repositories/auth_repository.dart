import '../entities/auth_user.dart';

abstract class AuthRepository {
  AuthUser? get currentUser;
  Stream<AuthUser?> authStateChanges();
  Future<AuthUser> signIn({required String email, required String password});
  Future<AuthUser> register({required String email, required String password});
  Future<void> signOut();
}
