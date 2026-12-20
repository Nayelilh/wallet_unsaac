import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

Movement _movement({String id = 'a', DateTime? date}) => Movement(
  id: id,
  title: 'Sueldo',
  category: 'Trabajo',
  amount: 100,
  type: MovementType.income,
  date: date ?? DateTime(2026, 11, 2),
);

void main() {
  group('igualdad por valor', () {
    test('dos Movement con los mismos datos son iguales', () {
      expect(_movement(), _movement());
    });

    test('la fecha forma parte de la identidad del Movement', () {
      expect(_movement(), isNot(_movement(date: DateTime(2026, 11, 3))));
    });

    test('dos WalletSummary con los mismos movimientos son iguales', () {
      expect(
        WalletSummary(movements: [_movement()]),
        WalletSummary(movements: [_movement()]),
      );
    });

    test('dos MovementsReady con el mismo resumen son iguales', () {
      expect(
        MovementsReady(WalletSummary(movements: [_movement()])),
        MovementsReady(WalletSummary(movements: [_movement()])),
      );
    });

    test('eventos con distinta carga útil no son iguales', () {
      expect(
        MovementAdded(_movement(id: 'a')),
        isNot(MovementAdded(_movement(id: 'b'))),
      );
    });
  });
}
