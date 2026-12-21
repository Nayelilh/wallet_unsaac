import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

class FlakyWalletRepository implements WalletRepository {
  FlakyWalletRepository(
    this._inner, {
    this.failLoads = 0,
    this.failWrites = 0,
    this.latency = const Duration(seconds: 2),
  });

  final WalletRepository _inner;
  final Duration latency;
  int failLoads;
  int failWrites;

  Future<T> _run<T>(bool isWrite, Future<T> Function() operation) async {
    await Future<void>.delayed(latency);
    if (isWrite && failWrites > 0) {
      failWrites--;
      throw Exception('Fallo simulado de escritura');
    }
    if (!isWrite && failLoads > 0) {
      failLoads--;
      throw Exception('Fallo simulado de lectura');
    }
    return operation();
  }

  @override
  Future<WalletSummary> loadSummary() => _run(false, _inner.loadSummary);

  @override
  Stream<WalletSummary> watchSummary() => _inner.watchSummary();

  @override
  Future<WalletSummary> updateMovement(Movement movement) =>
      _run(true, () => _inner.updateMovement(movement));

  @override
  Future<WalletSummary> addMovement(Movement movement) =>
      _run(true, () => _inner.addMovement(movement));

  @override
  Future<WalletSummary> removeMovement(String movementId) =>
      _run(true, () => _inner.removeMovement(movementId));

  @override
  Future<WalletSummary> clearMovements() => _run(true, _inner.clearMovements);
}
