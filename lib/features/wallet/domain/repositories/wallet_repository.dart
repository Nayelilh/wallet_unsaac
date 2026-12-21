import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

abstract interface class WalletRepository {
  Future<WalletSummary> loadSummary();
  Stream<WalletSummary> watchSummary();
  Future<WalletSummary> addMovement(Movement movement);
  Future<WalletSummary> removeMovement(String movementId);
  Future<WalletSummary> clearMovements();
  Future<WalletSummary> updateMovement(Movement movement);
}
