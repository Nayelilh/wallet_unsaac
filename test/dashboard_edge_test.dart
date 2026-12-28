import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'helpers/dashboard_host.dart';

void main() {
  group('Casos límite del panel', () {
    test('un filtro sin coincidencias da ceros y listas vacías sin fallar', () {
      final data = DashboardCalculator.build(
        WalletSummary(movements: dashSample),
        filter: DashboardFilter(from: DateTime(2030, 1, 1)),
      );
      expect(data.count, 0);
      expect(data.isEmpty, isTrue);
      expect(data.balance, 0);
      expect(data.categories, isEmpty);
      expect(data.months, isEmpty);
      expect(data.dailyBalance, isEmpty);
    });

    test('un rango invertido (desde mayor que hasta) no coincide con nada', () {
      final data = DashboardCalculator.build(
        WalletSummary(movements: dashSample),
        filter: DashboardFilter(
          from: DateTime(2026, 11, 10),
          to: DateTime(2026, 11, 1),
        ),
      );
      expect(data.count, 0);
    });

    test('el saldo es negativo cuando los egresos superan a los ingresos', () {
      final data = DashboardCalculator.build(
        WalletSummary(
          movements: [
            dashMovement('1', 'Sueldo', 100, MovementType.income, 2026, 11, 1),
            dashMovement('2', 'Renta', 300, MovementType.expense, 2026, 11, 2),
          ],
        ),
      );
      expect(data.balance, -200);
    });

    testWidgets('con saldo negativo el panel muestra el monto negativo', (tester) async {
      await pumpDashboard(
        tester,
        dashRepo([
          dashMovement('1', 'Sueldo', 100, MovementType.income, 2026, 11, 1),
          dashMovement('2', 'Renta', 300, MovementType.expense, 2026, 11, 2),
        ]),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('dash_balance')),
          matching: find.text(MoneyFormat.soles(-200)),
        ),
        findsOneWidget,
      );
    });

    testWidgets('un filtro sin datos muestra el mensaje y se puede quitar', (tester) async {
      await pumpDashboard(
        tester,
        dashRepo([
          dashMovement('1', 'Renta', 300, MovementType.expense, 2026, 11, 2),
        ]),
      );
      await tester.tap(find.byKey(const Key('dash_type_income')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash_no_results')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dash_type_all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dash_no_results')), findsNothing);
    });
  });
}
