import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Contrato de la capa de datos.
abstract interface class WalletRepository {
  Future<WalletSummary> loadSummary();
  Future<WalletSummary> addMovement(Movement movement);

  /// Idempotente: si el id no existe, devuelve el resumen sin cambios.
  Future<WalletSummary> removeMovement(String movementId);

  /// Reemplaza por id en la misma posición (Reto 1).
  Future<WalletSummary> updateMovement(Movement movement);

  Future<WalletSummary> clearMovements();
}
