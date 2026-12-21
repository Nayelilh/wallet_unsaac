import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';

final _sueldo = Movement(
  id: 'a',
  title: 'Sueldo',
  category: 'Trabajo',
  amount: 100,
  type: MovementType.income,
  date: DateTime(2026, 11, 2),
);
final _pasaje = Movement(
  id: 'b',
  title: 'Pasaje',
  category: 'Transporte',
  amount: 20,
  type: MovementType.expense,
  date: DateTime(2026, 11, 3),
);

void main() {
  group('Reto 3: papelera', () {
    test('el saldo ignora los movimientos de la papelera', () {
      final summary = WalletSummary(
        movements: [
          _sueldo,
          _pasaje.copyWith(deletedAt: DateTime(2026, 11, 9)),
        ],
      );
      expect(summary.active.map((m) => m.id), ['a']);
      expect(summary.trashed.map((m) => m.id), ['b']);
      expect(summary.balance, 100);
    });

    test('copyWith(clearDeletedAt) restaura sin cambiar el id', () {
      final trashed = _pasaje.copyWith(deletedAt: DateTime(2026, 11, 9));
      final restored = trashed.copyWith(clearDeletedAt: true);
      expect(restored.id, 'b');
      expect(restored.deletedAt, isNull);
    });

    test('eliminar y restaurar conserva el id', () async {
      final bloc = MovementsBloc(
        repository: InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [_sueldo, _pasaje],
        ),
      );
      addTearDown(bloc.close);

      bloc.add(const MovementsStarted());
      await bloc.stream.firstWhere((s) => s is MovementsReady);

      bloc.add(const MovementTrashed('a'));
      final trashedState =
          await bloc.stream.firstWhere(
                (s) => s is MovementsReady && s.summary.trashed.isNotEmpty,
              )
              as MovementsReady;
      expect(trashedState.summary.active.map((m) => m.id), ['b']);
      expect(trashedState.summary.trashed.map((m) => m.id), ['a']);
      expect(trashedState.summary.balance, -20);

      bloc.add(const MovementRestored('a'));
      final restored =
          await bloc.stream.firstWhere(
                (s) => s is MovementsReady && s.summary.trashed.isEmpty,
              )
              as MovementsReady;
      expect(restored.summary.active.map((m) => m.id), ['a', 'b']);
      expect(restored.summary.movements.first.deletedAt, isNull);
    });

    testWidgets('la papelera lista el movimiento y Restaurar lo devuelve', (
      tester,
    ) async {
      final bloc = MovementsBloc(
        repository: InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [
            _sueldo,
            _pasaje.copyWith(deletedAt: DateTime(2026, 11, 9)),
          ],
        ),
      )..add(const MovementsStarted());
      addTearDown(() {
        bloc.close();
      });

      await tester.pumpWidget(
        BlocProvider<MovementsBloc>.value(
          value: bloc,
          child: const MaterialApp(home: TrashPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pasaje'), findsOneWidget);

      await tester.tap(find.byKey(const Key('restore_b')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('trash_empty')), findsOneWidget);
      final ready = bloc.state as MovementsReady;
      expect(ready.summary.active.map((m) => m.id), ['a', 'b']);
    });
  });
}
