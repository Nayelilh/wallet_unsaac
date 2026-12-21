import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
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

Future<void> _pumpApp(WidgetTester tester, {bool withSession = false}) async {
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
}

GoRouter _routerOf(WidgetTester tester, Type screen) =>
    GoRouter.of(tester.element(find.byType(screen)));

Uri _uriOf(WidgetTester tester, Type screen) =>
    GoRouterState.of(tester.element(find.byType(screen))).uri;

void main() {
  group('Enlace profundo', () {
    testWidgets(
      'sin sesión, /movement/tx-001 pide login y recuerda el destino',
      (tester) async {
        await _pumpApp(tester);

        _routerOf(tester, LoginPage).go('/movement/tx-001');
        await tester.pumpAndSettle();

        expect(find.byType(LoginPage), findsOneWidget);
        final uri = _uriOf(tester, LoginPage);
        expect(uri.path, '/login');
        expect(uri.queryParameters['from'], '/movement/tx-001');
      },
    );

    testWidgets('con sesión, /login?from=/movement/tx-001 abre el detalle', (
      tester,
    ) async {
      await _pumpApp(tester, withSession: true);

      _routerOf(tester, WalletHomePage).go('/login?from=%2Fmovement%2Ftx-001');
      await tester.pumpAndSettle();

      expect(find.byType(MovementDetailPage), findsOneWidget);
      expect(find.text('tx-001'), findsOneWidget);
    });

    testWidgets('un from externo se ignora y se va a /home', (tester) async {
      await _pumpApp(tester, withSession: true);

      _routerOf(
        tester,
        WalletHomePage,
      ).go('/login?from=https%3A%2F%2Fevil.com');
      await tester.pumpAndSettle();

      expect(find.byType(WalletHomePage), findsOneWidget);
    });

    testWidgets('sin sesión, una ruta inexistente va al login sin from', (
      tester,
    ) async {
      await _pumpApp(tester);

      _routerOf(tester, LoginPage).go('/ruta-inexistente');
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(_uriOf(tester, LoginPage).queryParameters['from'], isNull);
    });
  });
}
