import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

class WalletSummary extends Equatable {
  const WalletSummary({required this.movements});

  /// Todos los movimientos, incluidos los de la papelera.
  final List<Movement> movements;

  List<Movement> get active =>
      movements.where((m) => !m.isDeleted).toList(growable: false);

  List<Movement> get trashed =>
      movements.where((m) => m.isDeleted).toList(growable: false);

  double get income => active
      .where((m) => m.isIncome)
      .fold<double>(0, (total, m) => total + m.amount);

  double get expenses => active
      .where((m) => !m.isIncome)
      .fold<double>(0, (total, m) => total + m.amount);

  double get balance => income - expenses;

  /// Vacío = sin movimientos activos.
  bool get isEmpty => active.isEmpty;

  @override
  List<Object?> get props => [movements];
}
