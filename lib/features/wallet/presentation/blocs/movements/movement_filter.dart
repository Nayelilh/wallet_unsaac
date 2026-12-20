import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Filtro de la lista. Es estado de presentación, no del dominio:
/// [WalletSummary] no sabe qué está mirando el usuario.
enum MovementFilter {
  all,
  income,
  expense;

  bool matches(Movement movement) => switch (this) {
    MovementFilter.all => true,
    MovementFilter.income => movement.isIncome,
    MovementFilter.expense => !movement.isIncome,
  };
}
