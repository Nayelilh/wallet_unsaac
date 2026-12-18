import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

final _a = Movement(id: 'a', title: 'Beca', category: 'Beca', amount: 100, type: MovementType.income, date: DateTime(2026, 11, 1));
final _b = Movement(id: 'b', title: 'Menu', category: 'Comida', amount: 30, type: MovementType.expense, date: DateTime(2026, 11, 2));
final _extra = Movement(id: 'c', title: 'Venta', category: 'Extra', amount: 20, type: MovementType.income, date: DateTime(2026, 11, 3));
final _seed = [_a, _b];
final _summary = WalletSummary(_seed);

MovementsBloc _build([WalletRepository? repo]) => MovementsBloc(
      repo ?? InMemoryWalletRepository(seed: _seed, latency: Duration.zero),
    );

void main() {
  group('Reto 1 - edicion', () {
    blocTest<MovementsBloc, MovementsState>(
      'conserva posicion y id, y el saldo se recalcula en el dominio',
      build: _build,
      seed: () => MovementsReady(_summary),
      act: (bloc) => bloc.add(MovementUpdated(_b.copyWith(amount: 50))),
      expect: () => [
        MovementsReady(WalletSummary([_a, _b.copyWith(amount: 50)])),
      ],
      verify: (bloc) {
        final s = (bloc.state as MovementsReady).summary;
        expect(s.movements.length, 2); // no se duplica
        expect(s.movements[1].id, 'b'); // misma posicion e id
        expect(s.balance, 50); // 100 - 50
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'id inexistente no emite (no duplica ni inventa movimientos)',
      build: _build,
      seed: () => MovementsReady(_summary),
      act: (bloc) => bloc.add(MovementUpdated(
        Movement(id: 'zzz', title: 'X', category: 'X', amount: 1, type: MovementType.income, date: DateTime(2026, 1, 1)),
      )),
      expect: () => <MovementsState>[],
    );

    test('copyWith no cambia el id', () {
      expect(_b.copyWith(title: 'Otro').id, _b.id);
    });
  });

  group('Reto 2 - guardado visible', () {
    blocTest<MovementsBloc, MovementsState>(
      'emite [Ready(isSaving: true), Ready(isSaving: false)]',
      build: _build,
      seed: () => MovementsReady(_summary),
      act: (bloc) => bloc.add(MovementAdded(_extra)),
      expect: () => [
        MovementsReady(_summary, isSaving: true),
        MovementsReady(WalletSummary([_extra, ..._seed])),
      ],
    );
  });

  group('Reto 3 - fallo con lista conservada', () {
    blocTest<MovementsBloc, MovementsState>(
      'fallo de alta emite Failure con previous (la lista no se pierde)',
      build: () => _build(_FailingRepository()),
      seed: () => MovementsReady(_summary),
      act: (bloc) => bloc.add(MovementAdded(_extra)),
      expect: () => [
        MovementsReady(_summary, isSaving: true),
        MovementsFailure(
          MovementsBloc.addFailureMessage,
          previous: MovementsReady(_summary),
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'fallo de carga inicial emite Failure sin previous (vista de error)',
      build: () => _build(_FailingRepository()),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );
  });

  group('Reto 4 - filtro por tipo', () {
    blocTest<MovementsBloc, MovementsState>(
      'filtro de ingresos: solo ingresos visibles y saldo intacto',
      build: _build,
      seed: () => MovementsReady(_summary),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => [MovementsReady(_summary, filter: MovementFilter.income)],
      verify: (bloc) {
        final s = bloc.state as MovementsReady;
        expect(s.visibleMovements, [_a]);
        expect(s.summary.balance, 70);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtro de egresos: solo egresos visibles y saldo intacto',
      build: _build,
      seed: () => MovementsReady(_summary),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.expense)),
      expect: () => [MovementsReady(_summary, filter: MovementFilter.expense)],
      verify: (bloc) {
        final s = bloc.state as MovementsReady;
        expect(s.visibleMovements, [_b]);
        expect(s.summary.balance, 70);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtro todos: muestra todo y saldo intacto',
      build: _build,
      seed: () => MovementsReady(_summary, filter: MovementFilter.expense),
      act: (bloc) => bloc.add(const MovementsFilterChanged(MovementFilter.all)),
      expect: () => [MovementsReady(_summary)],
      verify: (bloc) {
        final s = bloc.state as MovementsReady;
        expect(s.visibleMovements, _seed);
        expect(s.summary.balance, 70);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'el filtro se conserva al agregar un movimiento',
      build: _build,
      seed: () => MovementsReady(_summary, filter: MovementFilter.income),
      act: (bloc) => bloc.add(MovementAdded(_extra)),
      expect: () => [
        MovementsReady(_summary, isSaving: true, filter: MovementFilter.income),
        MovementsReady(WalletSummary([_extra, ..._seed]),
            filter: MovementFilter.income),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'MovementsFilterChanged se ignora si el estado no es Ready',
      build: _build,
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => <MovementsState>[],
    );
  });
}

class _FailingRepository implements WalletRepository {
  @override
  Future<WalletSummary> loadSummary() async => throw Exception('lectura');
  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('alta');
  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('edicion');
  @override
  Future<WalletSummary> removeMovement(String id) async =>
      throw Exception('baja');
  @override
  Future<WalletSummary> clearMovements() async => throw Exception('limpieza');
}
