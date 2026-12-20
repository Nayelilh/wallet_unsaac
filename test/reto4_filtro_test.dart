import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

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
final _beca = Movement(
  id: 'c',
  title: 'Beca',
  category: 'Beca',
  amount: 50,
  type: MovementType.income,
  date: DateTime(2026, 11, 4),
);

WalletSummary _base() => WalletSummary(movements: [_sueldo, _pasaje]);

WalletRepository _repo() => InMemoryWalletRepository(
  latency: Duration.zero,
  movements: [_sueldo, _pasaje],
);

void main() {
  group('Reto 4: filtro por tipo', () {
    blocTest<MovementsBloc, MovementsState>(
      'filtro ingresos: solo ingresos visibles y el saldo no cambia',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base()),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => [MovementsReady(_base(), filter: MovementFilter.income)],
      verify: (bloc) {
        final ready = bloc.state as MovementsReady;
        expect(ready.visibleMovements.map((m) => m.id), ['a']);
        expect(ready.summary.balance, 80);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtro egresos: solo egresos visibles y el saldo no cambia',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base()),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.expense)),
      verify: (bloc) {
        final ready = bloc.state as MovementsReady;
        expect(ready.visibleMovements.map((m) => m.id), ['b']);
        expect(ready.summary.balance, 80);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtro todos: vuelve a mostrar la lista completa',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base(), filter: MovementFilter.income),
      act: (bloc) => bloc.add(const MovementsFilterChanged(MovementFilter.all)),
      verify: (bloc) {
        final ready = bloc.state as MovementsReady;
        expect(ready.visibleMovements.map((m) => m.id), ['a', 'b']);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'el filtro se conserva al agregar un movimiento',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base(), filter: MovementFilter.expense),
      act: (bloc) => bloc.add(MovementAdded(_beca)),
      expect: () => [
        MovementsReady(_base(), isSaving: true, filter: MovementFilter.expense),
        MovementsReady(
          WalletSummary(movements: [_beca, _sueldo, _pasaje]),
          filter: MovementFilter.expense,
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'cambiar el filtro sin lista visible se ignora',
      build: () => MovementsBloc(repository: _repo()),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => <MovementsState>[],
    );

    test('filter forma parte de la igualdad de MovementsReady', () {
      expect(MovementsReady(_base()), MovementsReady(_base()));
      expect(
        MovementsReady(_base()),
        isNot(MovementsReady(_base(), filter: MovementFilter.income)),
      );
    });
  });
}
