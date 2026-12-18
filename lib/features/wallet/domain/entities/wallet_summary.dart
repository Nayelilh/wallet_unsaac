import 'package:equatable/equatable.dart';

import 'movement.dart';

/// Agregado del dominio: calcula ingresos, egresos y saldo.
class WalletSummary extends Equatable {
  const WalletSummary(this.movements);

  final List<Movement> movements;

  double get totalIncome => movements
      .where((m) => m.type == MovementType.income)
      .fold<double>(0, (sum, m) => sum + m.amount);

  double get totalExpense => movements
      .where((m) => m.type == MovementType.expense)
      .fold<double>(0, (sum, m) => sum + m.amount);

  double get balance => totalIncome - totalExpense;

  @override
  List<Object?> get props => [movements];
}
