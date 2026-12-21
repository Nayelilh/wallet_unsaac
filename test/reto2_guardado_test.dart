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

class _FailingRepository implements WalletRepository {
  @override
  Stream<WalletSummary> watchSummary() => const Stream.empty();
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
  group('Reto 2: guardado visible', () {
    test('isSaving es false por defecto', () {
      expect(MovementsReady(_base()).isSaving, isFalse);
    });

    test('isSaving forma parte de la igualdad', () {
      expect(MovementsReady(_base()), MovementsReady(_base()));
      expect(
        MovementsReady(_base()),
        isNot(MovementsReady(_base(), isSaving: true)),
      );
    });

    test('copyWith devuelve un estado nuevo sin modificar el original', () {
      final original = MovementsReady(_base());
      final saving = original.copyWith(isSaving: true);
      expect(original.isSaving, isFalse);
      expect(saving.isSaving, isTrue);
      expect(saving.summary, original.summary);
    });

    blocTest<MovementsBloc, MovementsState>(
      'el alta emite [Ready(isSaving: true), Ready(isSaving: false)]',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(MovementAdded(_beca)),
      expect: () => [
        MovementsReady(_base(), isSaving: true),
        MovementsReady(WalletSummary(movements: [_beca, _sueldo, _pasaje])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'si el alta falla emite guardando y luego el error',
      build: () => MovementsBloc(repository: _FailingRepository()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(MovementAdded(_beca)),
      expect: () => [
        MovementsReady(_base(), isSaving: true),
        MovementsFailure(MovementsBloc.addFailureMessage, summary: _base()),
      ],
    );
  });
}
