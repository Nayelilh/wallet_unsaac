import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

import 'helpers/dashboard_host.dart';

void main() {
  group('Reto 1: saldo acumulado por día', () {
    test('la serie con datos conocidos acumula el saldo', () {
      final data = DashboardCalculator.build(
        WalletSummary(movements: dashSample),
      );

      expect(data.dailyBalance.map((p) => p.balance), [
        1000,
        600,
        500,
        1000,
        950,
        800,
      ]);
      expect(data.dailyBalance.first.day, DateTime(2026, 10, 5));
      expect(data.dailyBalance.last.balance, data.balance);
    });

    test('dos movimientos del mismo día dan un solo punto', () {
      final data = DashboardCalculator.build(
        WalletSummary(
          movements: [
            dashMovement('1', 'A', 100, MovementType.income, 2026, 11, 1),
            dashMovement('2', 'B', 30, MovementType.expense, 2026, 11, 1),
          ],
        ),
      );

      expect(data.dailyBalance.length, 1);
      expect(data.dailyBalance.single.balance, 70);
    });

    test('el filtro recorta la serie y la reinicia en cero', () {
      final data = DashboardCalculator.build(
        WalletSummary(movements: dashSample),
        filter: DashboardFilter(from: DateTime(2026, 11, 1)),
      );

      expect(data.dailyBalance.map((p) => p.balance), [500, 450, 300]);
    });

    test('sin movimientos la serie queda vacía', () {
      final data = DashboardCalculator.build(
        const WalletSummary(movements: []),
      );

      expect(data.dailyBalance, isEmpty);
    });

    testWidgets('el panel dibuja la línea con datos', (tester) async {
      await pumpDashboard(tester, dashRepo());

      expect(find.byType(LineChart), findsOneWidget);
    });

    testWidgets('con un solo día muestra el mensaje en lugar de la línea', (
      tester,
    ) async {
      await pumpDashboard(
        tester,
        dashRepo([
          dashMovement('1', 'A', 100, MovementType.income, 2026, 11, 1),
          dashMovement('2', 'B', 30, MovementType.expense, 2026, 11, 1),
        ]),
      );

      expect(find.byKey(const Key('dash_line_empty')), findsOneWidget);
      expect(find.byType(LineChart), findsNothing);
    });
  });
}
