import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../../domain/failures/auth_failure.dart';

AuthFailure mapFirebaseAuthError(fb.FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-email':
      return const InvalidEmailFailure();
    case 'user-disabled':
      return const InvalidCredentialsFailure();
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return const InvalidCredentialsFailure();
    case 'email-already-in-use':
      return const EmailAlreadyInUseFailure();
    case 'weak-password':
      return const WeakPasswordFailure();
    case 'operation-not-allowed':
      return const ProviderNotEnabledFailure();
    case 'network-request-failed':
      return const NetworkFailure();
    case 'too-many-requests':
      return const TooManyRequestsFailure();
    default:
      return UnknownAuthFailure(e.message);
  }
}
