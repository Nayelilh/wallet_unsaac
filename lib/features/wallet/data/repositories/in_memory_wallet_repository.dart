import '../../domain/entities/movement.dart';
import '../../domain/entities/wallet_summary.dart';
import '../../domain/repositories/wallet_repository.dart';

class InMemoryWalletRepository implements WalletRepository {
  InMemoryWalletRepository({
    List<Movement>? seed,
    Duration latency = const Duration(milliseconds: 350),
  })  : _movements = List<Movement>.of(seed ?? _demoMovements),
        _latency = latency;

  // Copia propia: la lista recibida (o la de demostracion) no se muta.
  final List<Movement> _movements;
  final Duration _latency;

  @override
  Future<WalletSummary> loadSummary() async {
    await _simulateNetwork();
    return _snapshot();
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await _simulateNetwork();
    _movements.insert(0, movement);
    return _snapshot();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((m) => m.id == movement.id);
    if (index != -1) _movements[index] = movement; // no duplica, mantiene posicion
    return _snapshot();
  }

  @override
  Future<WalletSummary> removeMovement(String id) async {
    await _simulateNetwork();
    _movements.removeWhere((m) => m.id == id);
    return _snapshot();
  }

  @override
  Future<WalletSummary> clearMovements() async {
    await _simulateNetwork();
    _movements.clear();
    return _snapshot();
  }

  /// Vista inmutable: la interfaz no puede alterar el estado interno.
  WalletSummary _snapshot() =>
      WalletSummary(List<Movement>.unmodifiable(_movements));

  Future<void> _simulateNetwork() => Future<void>.delayed(_latency);

  static final List<Movement> _demoMovements = [
    Movement(id: 'd1', title: 'Beca de alimentacion', category: 'Beca', amount: 450, type: MovementType.income, date: DateTime(2026, 11, 2)),
    Movement(id: 'd2', title: 'Menu universitario', category: 'Comida', amount: 12.5, type: MovementType.expense, date: DateTime(2026, 11, 3)),
    Movement(id: 'd3', title: 'Pasaje Cusco centro', category: 'Transporte', amount: 4, type: MovementType.expense, date: DateTime(2026, 11, 4)),
    Movement(id: 'd4', title: 'Apoyo familiar', category: 'Familia', amount: 300, type: MovementType.income, date: DateTime(2026, 11, 5)),
    Movement(id: 'd5', title: 'Fotocopias del curso', category: 'Estudios', amount: 18, type: MovementType.expense, date: DateTime(2026, 11, 6)),
    Movement(id: 'd6', title: 'Venta de apuntes', category: 'Extra', amount: 60, type: MovementType.income, date: DateTime(2026, 11, 7)),
    Movement(id: 'd7', title: 'Recarga de celular', category: 'Servicios', amount: 20, type: MovementType.expense, date: DateTime(2026, 11, 8)),
  ];
}
