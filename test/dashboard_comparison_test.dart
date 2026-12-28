import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

import 'helpers/dashboard_host.dart';

WalletSummary _expenses(List<(int, int, double)> items) => WalletSummary(
  movements: [
    for (var i = 0; i < items.length; i++)
      dashMovement(
        '$i',
        'Gasto',
        items[i].$3,
        MovementType.expense,
        items[i].$1,
        items[i].$2,
        10,
      ),
  ],
);

void main() {
  group('Reto 2: comparación con el mes anterior', () {
    test('calcula la variación de egresos con datos conocidos', () {
      final data = DashboardCalculator.build(
        WalletSummary(movements: dashSample),
      );

      final comparison = data.comparison!;
      expect(comparison.year, 2026);
      expect(comparison.month, 11);
      expect(comparison.current, 200);
      expect(comparison.previous, 500);
      expect(comparison.changePercent, closeTo(-60, 1e-9));
    });

    test('si los egresos suben la variación es positiva', () {
      final data = DashboardCalculator.build(
        _expenses([(2026, 10, 100), (2026, 11, 150)]),
      );

      expect(data.comparison!.changePercent, closeTo(50, 1e-9));
    });

    test('mes anterior sin egresos: no hay división por cero', () {
      final data = DashboardCalculator.build(_expenses([(2026, 11, 150)]));

      expect(data.comparison!.previous, 0);
      expect(data.comparison!.changePercent, isNull);
    });

    test('sin egresos no hay comparación', () {
      final data = DashboardCalculator.build(
        WalletSummary(
          movements: [
            dashMovement('1', 'Beca', 500, MovementType.income, 2026, 11, 3),
          ],
        ),
      );

      expect(data.comparison, isNull);
    });

    test('enero se compara con diciembre del año anterior', () {
      final data = DashboardCalculator.build(
        _expenses([(2025, 12, 100), (2026, 1, 150)]),
      );

      final comparison = data.comparison!;
      expect(comparison.previousMonth, 12);
      expect(comparison.previousYear, 2025);
      expect(comparison.changePercent, closeTo(50, 1e-9));
    });

    test('la papelera no cuenta en la comparación', () {
      final data = DashboardCalculator.build(
        WalletSummary(
          movements: [
            ...dashSample,
            dashMovement(
              '9',
              'Otros',
              1000,
              MovementType.expense,
              2026,
              11,
              20,
              deletedAt: DateTime(2026, 11, 21),
            ),
          ],
        ),
      );

      expect(data.comparison!.current, 200);
    });

    test('el filtro de fechas no altera la comparación', () {
      final data = DashboardCalculator.build(
        WalletSummary(movements: dashSample),
        filter: DashboardFilter(from: DateTime(2026, 11, 1)),
      );

      expect(data.comparison!.changePercent, closeTo(-60, 1e-9));
    });

    testWidgets('la tarjeta muestra el porcentaje y el mes', (tester) async {
      await pumpDashboard(tester, dashRepo());

      expect(find.byKey(const Key('dash_comparison')), findsOneWidget);
      expect(find.text('-60.0 %'), findsOneWidget);
      expect(find.text('Egresos de noviembre'), findsOneWidget);
    });
  });
}
