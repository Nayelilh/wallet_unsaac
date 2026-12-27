import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

// Semilla determinista: fechas fijas y sin latencia, para que el estado
// esperado se pueda escribir sin cálculos ocultos.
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

WalletSummary _baseSummary() => WalletSummary(movements: [_sueldo, _pasaje]);

WalletRepository _repo() => InMemoryWalletRepository(
  latency: Duration.zero,
  movements: [_sueldo, _pasaje],
);

/// Repositorio falso: toda operación lanza una excepción.
class _FailingRepository implements WalletRepository {
  @override
  Future<WalletSummary> loadSummary() async => throw Exception('fallo');

  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.error(Exception('fallo'));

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
  group('MovementsBloc', () {
    // ---- Las tres pruebas obligatorias: inicial, alta y baja ----

    test('inicia en MovementsInitial', () {
      final bloc = MovementsBloc(repository: _repo());
      expect(bloc.state, const MovementsInitial());
      bloc.close();
    });

    blocTest<MovementsBloc, MovementsState>(
      'emite el resumen con el movimiento nuevo al agregar',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_baseSummary()),
      act: (bloc) => bloc.add(MovementAdded(_beca)),
      expect: () => [
        MovementsReady(_baseSummary(), isSaving: true),
        MovementsReady(WalletSummary(movements: [_beca, _sueldo, _pasaje])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite el resumen con el movimiento eliminado en la papelera',
      build: () => MovementsBloc(repository: _repo()),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await bloc.stream.firstWhere((state) => state is MovementsReady);
        bloc.add(const MovementRemoved('a'));
      },
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.summary.active.map((movement) => movement.id), ['b']);
        expect(state.summary.trashed.map((movement) => movement.id), ['a']);
        expect(
          state.summary.movements
              .firstWhere((movement) => movement.id == 'a')
              .deletedAt,
          isNotNull,
        );
      },
    );

    // ---- Ampliaciones ----

    blocTest<MovementsBloc, MovementsState>(
      'al iniciar emite Loading y luego Ready con el resumen',
      build: () => MovementsBloc(repository: _repo()),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [const MovementsLoading(), MovementsReady(_baseSummary())],
    );

    blocTest<MovementsBloc, MovementsState>(
      'no emite si el resumen no cambia (eliminar un id inexistente)',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_baseSummary()),
      act: (bloc) => bloc.add(const MovementRemoved('no-existe')),
      expect: () => <MovementsState>[],
    );

    blocTest<MovementsBloc, MovementsState>(
      'al vaciar emite Ready con la lista vacía',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_baseSummary()),
      act: (bloc) => bloc.add(const MovementsCleared()),
      expect: () => [const MovementsReady(WalletSummary(movements: []))],
    );

    // ---- Errores ----

    blocTest<MovementsBloc, MovementsState>(
      'si la lectura falla emite Loading y Failure',
      build: () => MovementsBloc(repository: _FailingRepository()),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'si el alta falla emite Failure con el mensaje estable',
      build: () => MovementsBloc(repository: _FailingRepository()),
      seed: () => MovementsReady(_baseSummary()),
      act: (bloc) => bloc.add(MovementAdded(_beca)),
      expect: () => [
        MovementsReady(_baseSummary(), isSaving: true),
        MovementsFailure(
          MovementsBloc.addFailureMessage,
          summary: _baseSummary(),
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'si la baja falla emite Failure con el mensaje estable',
      build: () => MovementsBloc(repository: _FailingRepository()),
      seed: () => MovementsReady(_baseSummary()),
      act: (bloc) => bloc.add(const MovementRemoved('a')),
      expect: () => [
        MovementsFailure(
          MovementsBloc.removeFailureMessage,
          summary: _baseSummary(),
        ),
      ],
    );
  });
}
