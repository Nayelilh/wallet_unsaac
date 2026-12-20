import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'fake_auth_repository.dart';

void main() {
  late FakeAuthRepository repo;

  setUp(() => repo = FakeAuthRepository());

  blocTest<AuthBloc, AuthState>(
    'emite Authenticated al iniciar sesión correctamente',
    build: () => AuthBloc(repo),
    act: (bloc) => bloc.add(
      const AuthLoginRequested(email: 'a@b.com', password: '123456'),
    ),
    expect: () => [
      const AuthLoading(),
      isA<Authenticated>(),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emite AuthError cuando las credenciales fallan',
    build: () {
      repo.nextFailure = const InvalidCredentialsFailure();
      return AuthBloc(repo);
    },
    act: (bloc) => bloc.add(
      const AuthLoginRequested(email: 'a@b.com', password: 'wrong'),
    ),
    expect: () => [
      const AuthLoading(),
      const AuthError('Correo o contraseña incorrectos.'),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emite Unauthenticated al cerrar sesión',
    build: () => AuthBloc(repo),
    seed: () => Authenticated(const AuthUser(uid: 'u1', email: 'a@b.com')),
    act: (bloc) => bloc.add(const AuthLogoutRequested()),
    expect: () => [const Unauthenticated()],
  );
}
