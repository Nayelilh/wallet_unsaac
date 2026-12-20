import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Recibe el contrato [WalletRepository], no la implementación concreta.
/// El estado inicial es [MovementsInitial]: la carga la inicia el evento
/// [MovementsStarted].
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this._repository}) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementRemoved>(_onRemoved);
    on<MovementsCleared>(_onCleared);
  }

  final WalletRepository _repository;

  /// Mensajes estables: la prueba y la pantalla usan los mismos textos.
  static const loadFailureMessage = 'No se pudieron cargar los movimientos.';
  static const addFailureMessage = 'No se pudo registrar el movimiento.';
  static const removeFailureMessage = 'No se pudo eliminar el movimiento.';
  static const clearFailureMessage = 'No se pudo vaciar el historial.';

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) {
    // Solo la carga inicial emite Loading.
    return _execute(
      emit,
      loadFailureMessage,
      _repository.loadSummary,
      showLoading: true,
    );
  }

  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    // Reto 2: si la lista ya está visible, emite una copia con isSaving
    // antes de esperar al repositorio. La lista no desaparece.
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(isSaving: true));
    }
    await _execute(
      emit,
      addFailureMessage,
      () => _repository.addMovement(event.movement),
    );
  }

  Future<void> _onRemoved(MovementRemoved event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      removeFailureMessage,
      () => _repository.removeMovement(event.movementId),
    );
  }

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(emit, clearFailureMessage, _repository.clearMovements);
  }

  /// Patrón común: ejecuta la operación y emite Ready o Failure.
  /// `emit.isDone` se revisa antes y después del await: si el bloc se cerró
  /// mientras esperaba, emitir lanzaría un StateError.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation, {
    bool showLoading = false,
  }) async {
    if (emit.isDone) return;
    if (showLoading) emit(const MovementsLoading());
    try {
      final summary = await operation();
      if (emit.isDone) return;
      emit(MovementsReady(summary));
    } on Exception {
      if (emit.isDone) return;
      emit(MovementsFailure(failureMessage));
    }
  }
}
