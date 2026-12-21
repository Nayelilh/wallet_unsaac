import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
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

WalletSummary _base() => WalletSummary(movements: [_sueldo, _pasaje]);

WalletRepository _repo() => InMemoryWalletRepository(
  latency: Duration.zero,
  movements: [_sueldo, _pasaje],
);

class _FailingRepository implements WalletRepository {
  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.value(const WalletSummary(movements: <Movement>[]));

  @override
  Future<WalletSummary> loadSummary() async => throw Exception('fallo');

  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('fallo');

  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw Exception('fallo');

  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('fallo');

  @override
  Future<WalletSummary> clearMovements() async => throw Exception('fallo');
}

void main() {
  group('Reto 1: edición', () {
    test('copyWith cambia los campos pedidos y conserva el id', () {
      final edited = _sueldo.copyWith(title: 'Sueldo corregido', amount: 200);
      expect(edited.id, _sueldo.id);
      expect(edited.title, 'Sueldo corregido');
      expect(edited.amount, 200);
      expect(_sueldo.amount, 100);
    });

    blocTest<MovementsBloc, MovementsState>(
      'MovementUpdated conserva la posición y cambia el saldo',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(MovementUpdated(_sueldo.copyWith(amount: 200))),
      expect: () {
        final updated = WalletSummary(
          movements: [_sueldo.copyWith(amount: 200), _pasaje],
        );
        return [
          MovementsReady(updated, isSaving: true),
          MovementsReady(updated),
        ];
      },
      verify: (bloc) {
        final summary = (bloc.state as MovementsReady).summary;
        expect(summary.movements.map((m) => m.id), ['a', 'b']);
        expect(summary.balance, 180);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'editar un id inexistente no emite un estado nuevo',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(
        MovementUpdated(
          Movement(
            id: 'no-existe',
            title: 'Fantasma',
            category: 'X',
            amount: 5,
            type: MovementType.expense,
            date: DateTime(2026, 11, 5),
          ),
        ),
      ),
      expect: () => <MovementsState>[],
    );

    blocTest<MovementsBloc, MovementsState>(
      'si el repositorio falla al editar emite Failure',
      build: () => MovementsBloc(repository: _FailingRepository()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(MovementUpdated(_sueldo.copyWith(amount: 200))),
      expect: () => [
        MovementsReady(
          WalletSummary(movements: [_sueldo.copyWith(amount: 200), _pasaje]),
          isSaving: true,
        ),
        MovementsFailure(MovementsBloc.updateFailureMessage, summary: _base()),
      ],
    );
    blocTest<MovementsBloc, MovementsState>(
      'rollback: tras el fallo la lista vuelve al resumen anterior',
      build: () => MovementsBloc(repository: _FailingRepository()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(MovementUpdated(_sueldo.copyWith(amount: 200))),
      verify: (bloc) {
        final failure = bloc.state as MovementsFailure;
        expect(failure.summary, _base());
        expect(failure.summary!.balance, 80); // el 200 optimista se descartó
      },
    );
  });
}
