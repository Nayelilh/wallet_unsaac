import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'fake_auth_repository.dart';

void main() {
  testWidgets('muestra validación local si los campos están vacíos', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthBloc(repo),
        child: const MaterialApp(home: LoginPage()),
      ),
    );

    await tester.tap(find.text('Ingresar'));
    await tester.pump();

    expect(find.text('Ingresa tu correo'), findsOneWidget);
    expect(find.text('Mínimo 6 caracteres'), findsOneWidget);
  });
}
