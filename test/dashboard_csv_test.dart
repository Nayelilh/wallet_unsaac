import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_csv.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

import 'helpers/dashboard_host.dart';

void main() {
  group('Reto 3: CSV del resumen', () {
    test('tiene cabecera, filas y saltos CRLF', () {
      final csv = DashboardCsv.categories(const [
        CategoryTotal(category: 'Vivienda', total: 400, count: 1),
        CategoryTotal(category: 'Alimentación', total: 250.5, count: 2),
      ]);

      expect(
        csv,
        'categoria,total,movimientos\r\n'
        'Vivienda,400.00,1\r\n'
        'Alimentación,250.50,2\r\n',
      );
    });

    test('escapa comas y comillas', () {
      final csv = DashboardCsv.categories(const [
        CategoryTotal(category: 'Café, "bar"', total: 10, count: 1),
      ]);

      expect(csv, contains('"Café, ""bar""",10.00,1'));
    });

    test('antepone apóstrofo a las celdas que parecen fórmulas', () {
      final csv = DashboardCsv.categories(const [
        CategoryTotal(category: '=SUMA(A1)', total: 1, count: 1),
        CategoryTotal(category: '@cmd', total: 2, count: 1),
      ]);

      expect(csv, contains("'=SUMA(A1),1.00,1"));
      expect(csv, contains("'@cmd,2.00,1"));
    });

    test('sin categorías solo lleva la cabecera', () {
      expect(
        DashboardCsv.categories(const []),
        'categoria,total,movimientos\r\n',
      );
    });

    testWidgets('el botón copia el CSV al portapapeles y avisa', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpDashboard(tester, dashRepo());

      await tester.tap(find.byKey(const Key('dash_export')));
      await tester.pumpAndSettle();

      expect(copied, startsWith('categoria,total,movimientos'));
      expect(copied, contains('Vivienda,400.00,1'));
      expect(find.text('Resumen copiado (3 categorías).'), findsOneWidget);
    });
  });
}
