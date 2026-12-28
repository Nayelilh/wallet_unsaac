import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

import 'helpers/dashboard_host.dart';

final _all = WalletSummary(movements: dashSample);

void main() {
  group('DashboardCalculator', () {
    test('suma ingresos, egresos, saldo y conteo', () {
      final data = DashboardCalculator.build(_all);

      expect(data.income, 1500);
      expect(data.expense, 700);
      expect(data.balance, 800);
      expect(data.count, 6);
    });

    test('ordena las categorías de egresos de mayor a menor', () {
      final data = DashboardCalculator.build(_all);

      expect(data.categoryType, MovementType.expense);
      expect(data.categories.map((c) => c.category), [
        'Vivienda',
        'Alimentación',
        'Transporte',
      ]);
      expect(data.categories.map((c) => c.total), [400, 250, 50]);
      expect(data.categories[1].count, 2);
    });

    test('agrupa por mes en orden cronológico', () {
      final data = DashboardCalculator.build(_all);

      expect(data.months, const [
        MonthlyTotal(year: 2026, month: 10, income: 1000, expense: 500),
        MonthlyTotal(year: 2026, month: 11, income: 500, expense: 200),
      ]);
    });

    test('el filtro por egresos suma solo egresos', () {
      final data = DashboardCalculator.build(
        _all,
        filter: const DashboardFilter(type: MovementType.expense),
      );

      expect(data.income, 0);
      expect(data.expense, 700);
      expect(data.balance, -700);
      expect(data.count, 4);
    });

    test('el filtro por ingresos usa ingresos en el gráfico circular', () {
      final data = DashboardCalculator.build(
        _all,
        filter: const DashboardFilter(type: MovementType.income),
      );

      expect(data.categoryType, MovementType.income);
      expect(data.categories.map((c) => c.category), ['Trabajo', 'Beca']);
    });

    test('el filtro por rango es inclusivo y se aplica antes de sumar', () {
      final data = DashboardCalculator.build(
        _all,
        filter: DashboardFilter(
          from: DateTime(2026, 11, 3),
          to: DateTime(2026, 11, 4),
        ),
      );

      expect(data.count, 2);
      expect(data.income, 500);
      expect(data.expense, 50);
    });

    test('un resumen vacío da ceros y listas vacías', () {
      final data = DashboardCalculator.build(
        const WalletSummary(movements: []),
      );

      expect(data.isEmpty, isTrue);
      expect(data.balance, 0);
      expect(data.categories, isEmpty);
      expect(data.months, isEmpty);
      expect(data.comparison, isNull);
    });

    test('la papelera no cuenta en el panel', () {
      final withTrash = WalletSummary(
        movements: [
          ...dashSample,
          dashMovement(
            '9',
            'Otros',
            999,
            MovementType.expense,
            2026,
            11,
            20,
            deletedAt: DateTime(2026, 11, 21),
          ),
        ],
      );

      final data = DashboardCalculator.build(withTrash);

      expect(data.expense, 700);
      expect(data.count, 6);
    });

    test('calcula 10 000 movimientos en menos de un segundo', () {
      final movements = [
        for (var i = 0; i < 10000; i++)
          dashMovement(
            '$i',
            'Cat ${i % 12}',
            10.0 + i % 7,
            i.isEven ? MovementType.income : MovementType.expense,
            2026,
            1 + i % 12,
            1 + i % 28,
          ),
      ];
      final stopwatch = Stopwatch()..start();

      final data = DashboardCalculator.build(
        WalletSummary(movements: movements),
      );
      stopwatch.stop();

      expect(data.count, 10000);
      expect(stopwatch.elapsedMilliseconds, lessThan(1000));
    });
  });
}
