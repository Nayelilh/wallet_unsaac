import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Búsqueda por título o categoría, sin distinguir mayúsculas ni espacios
/// alrededor. Un texto vacío coincide con todo.
extension MovementSearch on Movement {
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    return q.isEmpty ||
        title.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q);
  }
}