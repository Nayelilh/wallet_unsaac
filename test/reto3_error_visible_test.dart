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

/// Falla las primeras [failuresLeft] operaciones y luego delega.
class _FlakyRepository implements WalletRepository {
  _FlakyRepository(this._inner) : failuresLeft = 1;
  final WalletRepository _inner;
  int failuresLeft;

  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.value(const WalletSummary(movements: <Movement>[]));

  Future<T> _guard<T>(Future<T> Function() operation) async {
    if (failuresLeft > 0) {
      failuresLeft--;
      throw Exception('fallo simulado');
    }
    return operation();
  }

  @override
  Future<WalletSummary> loadSummary() => _guard(_inner.loadSummary);
  @override
  Future<WalletSummary> addMovement(Movement movement) =>
      _guard(() => _inner.addMovement(movement));
  @override
  Future<WalletSummary> removeMovement(String movementId) =>
      _guard(() => _inner.removeMovement(movementId));
  @override
  Future<WalletSummary> updateMovement(Movement movement) =>
      _guard(() => _inner.updateMovement(movement));
  @override
  Future<WalletSummary> clearMovements() => _guard(_inner.clearMovements);
}

void main() {
  group('Reto 3: error visible y reintento', () {
    blocTest<MovementsBloc, MovementsState>(
      'un fallo de baja conserva el resumen dentro del estado de error',
      build: () => MovementsBloc(repository: _FlakyRepository(_repo())),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(const MovementRemoved('a')),
      expect: () => [
        MovementsFailure(MovementsBloc.removeFailureMessage, summary: _base()),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'un fallo de la carga inicial no tiene resumen (vista de error)',
      build: () => MovementsBloc(repository: _FlakyRepository(_repo())),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
      verify: (bloc) {
        expect((bloc.state as MovementsFailure).summary, isNull);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'un fallo de alta emite guardando y luego el error con el resumen',
      build: () => MovementsBloc(repository: _FlakyRepository(_repo())),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(MovementAdded(_beca)),
      expect: () => [
        MovementsReady(_base(), isSaving: true),
        MovementsFailure(MovementsBloc.addFailureMessage, summary: _base()),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'Reintentar recarga el resumen sin spinner y no repite el alta fallida',
      build: () => MovementsBloc(repository: _FlakyRepository(_repo())),
      seed: () => MovementsReady(_base()),
      act: (bloc) async {
        bloc.add(MovementAdded(_beca));
        await bloc.stream.firstWhere((s) => s is MovementsFailure);
        bloc.add(const MovementsStarted());
      },
      wait: const Duration(milliseconds: 20),
      expect: () => [
        MovementsReady(_base(), isSaving: true),
        MovementsFailure(MovementsBloc.addFailureMessage, summary: _base()),
        MovementsReady(_base()), // recargó; la beca NO se registró sola
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'tras un fallo, el siguiente intento vuelve a guardar y lo logra',
      build: () => MovementsBloc(repository: _FlakyRepository(_repo())),
      seed: () => MovementsReady(_base()),
      act: (bloc) async {
        bloc.add(MovementAdded(_beca));
        await bloc.stream.firstWhere((s) => s is MovementsFailure);
        bloc.add(MovementAdded(_beca));
      },
      wait: const Duration(milliseconds: 20),
      expect: () => [
        MovementsReady(_base(), isSaving: true),
        MovementsFailure(MovementsBloc.addFailureMessage, summary: _base()),
        MovementsReady(_base(), isSaving: true),
        MovementsReady(WalletSummary(movements: [_beca, _sueldo, _pasaje])),
      ],
    );
  });
}
