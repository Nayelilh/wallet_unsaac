import 'package:bloc/bloc.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import '../../data/mappers/firebase_auth_error_mapper.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/failures/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthSessionExpired>(_onSessionExpired);
  }

  final AuthRepository _repository;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final current = _repository.currentUser;
    emit(current != null ? Authenticated(current) : const Unauthenticated());

    await emit.forEach<AuthUser?>(
      _repository.authStateChanges(),
      onData: (user) =>
          user != null ? Authenticated(user) : const Unauthenticated(),
      onError: (_, _) => const AuthError('Error al leer la sesión.'),
    );
  }

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.signIn(
        email: event.email,
        password: event.password,
      );
      emit(Authenticated(user));
    } on AuthFailure catch (f) {
      emit(AuthError(f.message));
    } on FirebaseAuthException catch (e) {
      emit(AuthError(mapFirebaseAuthError(e).message));
    } catch (_) {
      emit(const AuthError('No se pudo iniciar sesión.'));
    }
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.register(
        email: event.email,
        password: event.password,
      );
      emit(Authenticated(user));
    } on AuthFailure catch (f) {
      emit(AuthError(f.message));
    } on FirebaseAuthException catch (e) {
      emit(AuthError(mapFirebaseAuthError(e).message));
    } catch (_) {
      emit(const AuthError('No se pudo crear la cuenta.'));
    }
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.signOut();
    emit(const Unauthenticated());
  }

  Future<void> _onSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.signOut();
    emit(
      const Unauthenticated(
        message: 'Tu sesión expiró. Vuelve a iniciar sesión.',
      ),
    );
  }
}
