import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';

import '../test/features/auth/fake_auth_repository.dart';
import '../test/helpers/memory_theme_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('acceso, billetera y panel con gráficas', (tester) async {
    await tester.pumpWidget(
      WalletApp(
        authRepository: FakeAuthRepository(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        themePreferences: MemoryThemePreferences(),
        initialThemeMode: ThemeMode.light,
      ),
    );
    await tester.pumpAndSettle();

    // 1. Acceso con la cuenta de demostración.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ana@unsaac.edu.pe');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    // 2. Billetera visible tras iniciar sesión.
    expect(find.text('Wallet UNSAAC'), findsWidgets);

    // 3. Pestaña Panel con las gráficas.
    await tester.tap(find.text('Panel'));
    await tester.pumpAndSettle();
    expect(find.byType(PieChart), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(BarChart),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(BarChart), findsOneWidget);
  });
}
