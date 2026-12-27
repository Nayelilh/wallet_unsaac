import 'package:equatable/equatable.dart';

/// Cuántas unidades de [target] vale una de [base].
class ExchangeRate extends Equatable {
  const ExchangeRate({
    required this.base,
    required this.target,
    required this.rate,
    required this.updatedAt,
    this.authenticated = false,
  });

  final String base;
  final String target;
  final double rate;
  final DateTime updatedAt;

  /// `true` si se consultó con clave (Reto 3).
  final bool authenticated;

  @override
  List<Object?> get props => [base, target, rate, updatedAt, authenticated];
}
