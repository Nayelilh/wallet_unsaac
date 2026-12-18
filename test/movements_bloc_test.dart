import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

// Semilla determinista: fechas fijas, ids fijos, sin latencia.
final _income = Movement(
  id: 'a',
  title: 'Beca',
  category: 'Beca',
  amount: 100,
  type: MovementType.income,
  date: DateTime(2026, 11, 1),
);
final _expense = Movement(
  id: 'b',
  title: 'Menu',
  category: 'Comida',
  amount: 30,
  type: MovementType.expense,
  date: DateTime(2026, 11, 2),
);
final _extra = Movement(
  id: 'c',
  title: 'Venta',
  category: 'Extra',
  amount: 20,
  type: MovementType.income,
  date: DateTime(2026, 11, 3),
);
final _seed = [_income, _expense];

MovementsBloc _buildBloc([WalletRepository? repository]) => MovementsBloc(
      repository ??
          InMemoryWalletRepository(seed: _seed, latency: Duration.zero),
    );

void main() {
  group('MovementsBloc', () {
    // 1) OBLIGATORIA: estado inicial
    test('el estado inicial es MovementsInitial', () {
      expect(_buildBloc().state, const MovementsInitial());
    });

    // 2) carga inicial
    blocTest<MovementsBloc, MovementsState>(
      'MovementsStarted emite Loading y luego Ready',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(_seed)),
      ],
    );

    // 3) OBLIGATORIA: alta
    blocTest<MovementsBloc, MovementsState>(
      'MovementAdded emite Ready con el movimiento nuevo (sin Loading)',
      build: _buildBloc,
      act: (bloc) => bloc.add(MovementAdded(_extra)),
      expect: () => [
        MovementsReady(WalletSummary([_extra, ..._seed])),
      ],
      verify: (bloc) {
        final summary = (bloc.state as MovementsReady).summary;
        expect(summary.balance, 90); // 100 + 20 - 30
      },
    );

    // 4) OBLIGATORIA: baja
    blocTest<MovementsBloc, MovementsState>(
      'MovementRemoved emite Ready sin el movimiento eliminado',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementRemoved('b')),
      expect: () => [
        MovementsReady(WalletSummary([_income])),
      ],
    );

    // 5) supresion de emisiones
    blocTest<MovementsBloc, MovementsState>(
      'MovementRemoved con id inexistente no emite',
      build: _buildBloc,
      seed: () => MovementsReady(WalletSummary(_seed)),
      act: (bloc) => bloc.add(const MovementRemoved('no-existe')),
      expect: () => <MovementsState>[],
    );

    // 6) limpieza
    blocTest<MovementsBloc, MovementsState>(
      'MovementsCleared emite Ready con historial vacio',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementsCleared()),
      expect: () => [const MovementsReady(WalletSummary([]))],
    );

    // 7-9) caminos de error
    blocTest<MovementsBloc, MovementsState>(
      'error de lectura emite Loading y Failure',
      build: () => _buildBloc(_FailingRepository()),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'error de alta emite Failure con el mensaje de alta',
      build: () => _buildBloc(_FailingRepository()),
      act: (bloc) => bloc.add(MovementAdded(_extra)),
      expect: () => [const MovementsFailure(MovementsBloc.addFailureMessage)],
    );

    blocTest<MovementsBloc, MovementsState>(
      'error de baja emite Failure con el mensaje de baja',
      build: () => _buildBloc(_FailingRepository()),
      act: (bloc) => bloc.add(const MovementRemoved('a')),
      expect: () =>
          [const MovementsFailure(MovementsBloc.removeFailureMessage)],
    );
  });
}

/// Repositorio falso: todas las operaciones lanzan una Exception.
class _FailingRepository implements WalletRepository {
  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
    throw Exception('fallo');
  @override
  Future<WalletSummary> loadSummary() async => throw Exception('lectura');

  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('alta');

  @override
  Future<WalletSummary> removeMovement(String id) async =>
      throw Exception('baja');

  @override
  Future<WalletSummary> clearMovements() async => throw Exception('limpieza');
}
