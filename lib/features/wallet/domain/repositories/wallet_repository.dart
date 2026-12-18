import '../entities/movement.dart';
import '../entities/wallet_summary.dart';

/// Contrato del repositorio. Cada operacion devuelve el resumen actualizado.
abstract interface class WalletRepository {
  Future<WalletSummary> loadSummary();

  Future<WalletSummary> addMovement(Movement movement);

  /// Idempotente: si el id no existe, no falla y devuelve el resumen actual.
  /// Reemplaza el movimiento que tenga el mismo id, conservando su posicion.
  /// Si el id no existe, no falla y devuelve el resumen actual.
  Future<WalletSummary> updateMovement(Movement movement);

  Future<WalletSummary> removeMovement(String id);

  Future<WalletSummary> clearMovements();
}
