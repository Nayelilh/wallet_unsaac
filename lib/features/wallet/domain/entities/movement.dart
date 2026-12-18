import 'package:equatable/equatable.dart';

enum MovementType { income, expense }

/// Movimiento de la billetera. Igualdad por valor: todos los campos
/// (incluida la fecha) definen la identidad.
class Movement extends Equatable {
  const Movement({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
  });

  final String id;
  final String title;
  final String category;

  /// Monto siempre positivo; el signo lo da [type].
  final double amount;
  final MovementType type;
  final DateTime date;

  bool get isIncome => type == MovementType.income;

  /// Copia con cambios. NO permite cambiar [id]: si el id cambia, deja de ser
  /// el mismo movimiento y la edicion/eliminacion posterior falla.
  Movement copyWith({
    String? title,
    String? category,
    double? amount,
    MovementType? type,
    DateTime? date,
  }) =>
      Movement(
        id: id,
        title: title ?? this.title,
        category: category ?? this.category,
        amount: amount ?? this.amount,
        type: type ?? this.type,
        date: date ?? this.date,
      );

  @override
  List<Object?> get props => [id, title, category, amount, type, date];
}
