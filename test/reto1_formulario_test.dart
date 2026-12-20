import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/edit_movement_dialog.dart';

final _movement = Movement(
  id: 'a',
  title: 'Sueldo',
  category: 'Trabajo',
  amount: 100,
  type: MovementType.income,
  date: DateTime(2026, 11, 2),
);

/// Abre el formulario desde un botón y guarda en [result] lo que devuelve.
Future<void> _open(
  WidgetTester tester,
  void Function(Movement?) onResult,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                onResult(
                  await showDialog<Movement>(
                    context: context,
                    builder: (_) => EditMovementDialog(movement: _movement),
                  ),
                );
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

void main() {
  group('Reto 1: formulario de edición', () {
    testWidgets('precarga el título y el monto del movimiento', (tester) async {
      await _open(tester, (_) {});
      expect(find.text('Sueldo'), findsOneWidget);
      expect(find.text('100.00'), findsOneWidget);
    });

    testWidgets('rechaza un monto inválido y no cierra el formulario', (
      tester,
    ) async {
      Movement? result;
      await _open(tester, (m) => result = m);

      await tester.enterText(find.byType(TextFormField).last, 'abc');
      await tester.tap(find.text('Guardar'));
      await tester.pump();

      expect(find.text('Monto positivo, máximo 2 decimales'), findsOneWidget);
      expect(find.text('Editar movimiento'), findsOneWidget);
      expect(result, isNull);
    });

    testWidgets('acepta coma decimal y conserva el id', (tester) async {
      Movement? result;
      await _open(tester, (m) => result = m);

      await tester.enterText(find.byType(TextFormField).last, '80,50');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.amount, 80.5);
      expect(result!.id, 'a');
    });

    testWidgets('cancelar no devuelve ningún movimiento', (tester) async {
      Movement? result = _movement; // valor distinto de null a propósito
      await _open(tester, (m) => result = m);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(result, isNull);
    });
  });
}
