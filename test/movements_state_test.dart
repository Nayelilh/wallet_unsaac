import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

Movement _m(String id, {double amount = 10}) => Movement(
      id: id,
      title: 'T',
      category: 'C',
      amount: amount,
      type: MovementType.income,
      date: DateTime(2026, 11, 1),
    );

void main() {
  test('Initial y Loading no son iguales aunque props sea vacio', () {
    expect(const MovementsInitial(), isNot(const MovementsLoading()));
  });

  test('dos Ready con el mismo resumen son iguales', () {
    expect(
      MovementsReady(WalletSummary([_m('a')])),
      MovementsReady(WalletSummary([_m('a')])),
    );
  });

  test('dos Ready con resumenes distintos no son iguales', () {
    expect(
      MovementsReady(WalletSummary([_m('a')])),
      isNot(MovementsReady(WalletSummary([_m('a', amount: 99)]))),
    );
  });

  test('dos Failure con el mismo mensaje son iguales', () {
    expect(const MovementsFailure('x'), const MovementsFailure('x'));
  });

  test('los eventos comparan por tipo y carga util', () {
    expect(const MovementRemoved('a'), const MovementRemoved('a'));
    expect(const MovementRemoved('a'), isNot(const MovementRemoved('b')));
    expect(MovementAdded(_m('a')), MovementAdded(_m('a')));
    expect(const MovementsStarted(), isNot(const MovementsCleared()));
  });
}
