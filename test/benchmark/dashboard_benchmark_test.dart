import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

List<Movement> _generate(int count) => [
  for (var i = 0; i < count; i++)
    Movement(
      id: '$i',
      title: 'Mov $i',
      category: 'Cat ${i % 12}',
      amount: 10.0 + (i % 97),
      type: i % 3 == 0 ? MovementType.income : MovementType.expense,
      date: DateTime(2026, 1 + i % 12, 1 + i % 28),
    ),
];

// Función de nivel superior: la requiere compute para ejecutarse en un isolate.
DashboardData _buildDashboard(WalletSummary summary) =>
    DashboardCalculator.build(summary);

/// Mediana de [runs] ejecuciones, después de un calentamiento.
Future<double> _medianMs(Future<void> Function() action, {int runs = 7}) async {
  await action(); // calentamiento
  final times = <int>[];
  for (var i = 0; i < runs; i++) {
    final stopwatch = Stopwatch()..start();
    await action();
    stopwatch.stop();
    times.add(stopwatch.elapsedMicroseconds);
  }
  times.sort();
  return times[times.length ~/ 2] / 1000;
}

void main() {
  for (final count in [1000, 10000]) {
    test('mide el cálculo del panel con $count movimientos', () async {
      final summary = WalletSummary(movements: _generate(count));

      final direct = await _medianMs(() async {
        DashboardCalculator.build(summary);
      });
      final isolate = await _medianMs(() async {
        await compute(_buildDashboard, summary);
      });

      // ignore: avoid_print
      print(
        'RESULTADO n=$count  directo=${direct.toStringAsFixed(2)} ms  '
        'compute=${isolate.toStringAsFixed(2)} ms',
      );

      // Umbrales generosos: el modo de prueba (JIT) es más lento que producción.
      expect(direct, lessThan(count == 1000 ? 250 : 1000));
    });
  }
}
