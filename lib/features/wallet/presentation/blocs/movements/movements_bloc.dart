import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this._repository}) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementRemoved>(_onRemoved);
    on<MovementUpdated>(_onUpdated);
    on<MovementsCleared>(_onCleared);
  }

  final WalletRepository _repository;

  static const loadFailureMessage = 'No se pudieron cargar los movimientos.';
  static const addFailureMessage = 'No se pudo registrar el movimiento.';
  static const removeFailureMessage = 'No se pudo eliminar el movimiento.';
  static const updateFailureMessage = 'No se pudo editar el movimiento.';
  static const clearFailureMessage = 'No se pudo vaciar el historial.';

  /// Último resumen que el usuario está viendo (de Ready o de Failure).
  /// Es null si todavía no hay nada visible.
  WalletSummary? get _visibleSummary {
    final current = state;
    return switch (current) {
      MovementsReady(:final summary) => summary,
      MovementsFailure(:final summary) => summary,
      _ => null,
    };
  }

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) {
    // Solo muestra Loading si no hay nada visible: un reintento con la lista
    // en pantalla no debe reemplazarla por un spinner.
    return _execute(
      emit,
      loadFailureMessage,
      _repository.loadSummary,
      showLoading: _visibleSummary == null,
    );
  }

  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    final visible = _visibleSummary;
    if (visible != null) {
      emit(MovementsReady(visible, isSaving: true));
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

  Future<void> _onUpdated(MovementUpdated event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      updateFailureMessage,
      () => _repository.updateMovement(event.movement),
    );
  }

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(emit, clearFailureMessage, _repository.clearMovements);
  }

  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation, {
    bool showLoading = false,
  }) async {
    if (emit.isDone) return;
    // Se guarda antes de la operación: si falla, el Failure lo conserva.
    final visible = _visibleSummary;
    if (showLoading) emit(const MovementsLoading());
    try {
      final summary = await operation();
      if (emit.isDone) return;
      emit(MovementsReady(summary));
    } on Exception {
      if (emit.isDone) return;
      emit(MovementsFailure(failureMessage, summary: visible));
    }
  }
}
