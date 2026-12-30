import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

final _original = Movement(
  id: 'm-1',
  title: 'Pasaje',
  category: 'Transporte',
  amount: 10,
  type: MovementType.expense,
  date: DateTime(2026, 12, 1),
);
final _updated = Movement(
  id: 'm-1',
  title: 'Pasaje actualizado',
  category: 'Transporte',
  amount: 12,
  type: MovementType.expense,
  date: DateTime(2026, 12, 1),
);

class _UpdateFailureRepository implements WalletRepository {
  @override
  Stream<WalletSummary> watchSummary() =>
      Stream.value(WalletSummary(movements: [_original]));

  @override
  Future<WalletSummary> loadSummary() async =>
      WalletSummary(movements: [_original]);

  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('fallo de escritura');

  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('fallo de escritura');

  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw Exception('fallo de escritura');

  @override
  Future<WalletSummary> clearMovements() async =>
      throw Exception('fallo de escritura');
}

class _StreamFailureRepository extends _UpdateFailureRepository {
  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.error(Exception('fallo del stream'));
}

void main() {
  group('Hito 1 · movimientos y errores', () {
    blocTest<MovementsBloc, MovementsState>(
      'actualiza el movimiento y conserva su id',
      build: () => MovementsBloc(
        repository: InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [_original],
        ),
      ),
      seed: () => MovementsReady(WalletSummary(movements: [_original])),
      act: (bloc) => bloc.add(MovementUpdated(_updated)),
      expect: () => [
        MovementsReady(WalletSummary(movements: [_updated]), isSaving: true),
        MovementsReady(WalletSummary(movements: [_updated])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'revierte la edición optimista y muestra error si falla Firestore',
      build: () => MovementsBloc(repository: _UpdateFailureRepository()),
      seed: () => MovementsReady(WalletSummary(movements: [_original])),
      act: (bloc) => bloc.add(MovementUpdated(_updated)),
      expect: () => [
        MovementsReady(WalletSummary(movements: [_updated]), isSaving: true),
        MovementsFailure(
          MovementsBloc.updateFailureMessage,
          summary: WalletSummary(movements: [_original]),
        ),
      ],
    );

    test('el stream de movimientos puede entregar un error', () async {
      final bloc = MovementsBloc(repository: _StreamFailureRepository());
      final failure = bloc.stream.firstWhere(
        (state) => state is MovementsFailure,
      );
      bloc.add(const MovementsStarted());
      expect(await failure, isA<MovementsFailure>());
      await bloc.close();
    });
  });
}
