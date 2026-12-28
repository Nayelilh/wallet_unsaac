import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/utils/money.dart';

import 'helpers/dashboard_host.dart';

Finder _inside(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

void main() {
  group('DashboardPage', () {
    testWidgets('muestra indicadores y las gráficas', (tester) async {
      await pumpDashboard(tester, dashRepo());

      expect(_inside('dash_income', MoneyFormat.soles(1500)), findsOneWidget);
      expect(_inside('dash_expense', MoneyFormat.soles(700)), findsOneWidget);
      expect(_inside('dash_balance', MoneyFormat.soles(800)), findsOneWidget);
      expect(find.text('6 movimientos en el período'), findsOneWidget);
      expect(find.byType(PieChart), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
    });

    testWidgets('el filtro por egresos recalcula los indicadores', (
      tester,
    ) async {
      await pumpDashboard(tester, dashRepo());

      await tester.tap(find.byKey(const Key('dash_type_expense')));
      await tester.pumpAndSettle();

      expect(_inside('dash_income', MoneyFormat.soles(0)), findsOneWidget);
      expect(_inside('dash_expense', MoneyFormat.soles(700)), findsOneWidget);
      expect(find.text('4 movimientos en el período'), findsOneWidget);
    });

    testWidgets('sin movimientos muestra el estado vacío', (tester) async {
      await pumpDashboard(tester, dashRepo(const []));

      expect(find.byKey(const Key('dash_empty')), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
    });

    testWidgets('si la carga falla muestra el error con Reintentar', (
      tester,
    ) async {
      await pumpDashboard(tester, FailingWalletRepository());

      expect(find.byKey(const Key('dash_retry')), findsOneWidget);
    });
  });
}
