import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/route_error_page.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'features/auth/fake_auth_repository.dart';

class _MemoryThemePreferences implements ThemePreferences {
  ThemeMode? _mode;

  @override
  Future<ThemeMode?> readMode() async => _mode;

  @override
  Future<void> writeMode(ThemeMode mode) async => _mode = mode;
}

Future<FakeAuthRepository> _pumpApp(
  WidgetTester tester, {
  bool withSession = false,
}) async {
  tester.view.physicalSize = const Size(1000, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final repo = FakeAuthRepository();
  if (withSession) {
    await repo.signIn(email: 'ana@unsaac.edu.pe', password: '123456');
  }
  await tester.pumpWidget(
    WalletApp(
      authRepository: repo,
      firebaseStatus: const FirebaseStatus.notConfigured(),
      themePreferences: _MemoryThemePreferences(),
      initialThemeMode: ThemeMode.light,
    ),
  );
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 1));
  return repo;
}

GoRouter _routerOf(WidgetTester tester, Type screen) =>
    GoRouter.of(tester.element(find.byType(screen)));

void main() {
  testWidgets('1. sin sesión, /home redirige a /login', (tester) async {
    await _pumpApp(tester);
    expect(find.byType(LoginPage), findsOneWidget);

    _routerOf(tester, LoginPage).go('/home');
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(WalletHomePage), findsNothing);
  });

  testWidgets('2. con sesión, /login redirige a /home', (tester) async {
    await _pumpApp(tester, withSession: true);
    expect(find.byType(WalletHomePage), findsOneWidget);

    _routerOf(tester, WalletHomePage).go('/login');
    await tester.pumpAndSettle();

    expect(find.byType(WalletHomePage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
  });

  testWidgets('3. cerrar sesión desde el perfil vuelve al login',
      (tester) async {
    await _pumpApp(tester, withSession: true);

    _routerOf(tester, WalletHomePage).go('/profile');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout-button')));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byKey(const Key('logout-button')), findsNothing);
  });

  testWidgets('4. /movement/tx-001 muestra el detalle con el id',
      (tester) async {
    await _pumpApp(tester, withSession: true);

    _routerOf(tester, WalletHomePage).go('/movement/tx-001');
    await tester.pumpAndSettle();

    expect(find.byType(MovementDetailPage), findsOneWidget);
    expect(find.text('tx-001'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });

  testWidgets('5. una ruta inexistente muestra la página de error',
      (tester) async {
    await _pumpApp(tester, withSession: true);

    _routerOf(tester, WalletHomePage).go('/ruta-inexistente');
    await tester.pumpAndSettle();

    expect(find.byType(RouteErrorPage), findsOneWidget);
    expect(find.text('Esta página no existe'), findsOneWidget);
  });
}