import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/wallet_summary.dart';
import '../../../domain/repositories/wallet_repository.dart';
import 'movements_event.dart';
import 'movements_state.dart';

class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc(this._repository) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementsCleared>(_onCleared);
    on<MovementsFilterChanged>(_onFilterChanged);
  }

  final WalletRepository _repository;

  static const loadFailureMessage = 'No se pudieron cargar los movimientos.';
  static const addFailureMessage = 'No se pudo registrar el movimiento.';
  static const updateFailureMessage = 'No se pudo editar el movimiento.';
  static const removeFailureMessage = 'No se pudo eliminar el movimiento.';
  static const clearFailureMessage = 'No se pudo vaciar el historial.';

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    emit(const MovementsLoading());
    await _execute(emit, _repository.loadSummary, loadFailureMessage);
  }

  /// Reto 2: si ya hay lista, emite una copia con isSaving antes de guardar.
  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(isSaving: true));
    }
    await _execute(
      emit,
      () => _repository.addMovement(event.movement),
      addFailureMessage,
    );
  }

  Future<void> _onUpdated(
      MovementUpdated event,
      Emitter<MovementsState> emit,
    ) =>
        _execute(
          emit,
          () => _repository.updateMovement(event.movement),
          updateFailureMessage,
        );

  Future<void> _onRemoved(
    MovementRemoved event,
    Emitter<MovementsState> emit,
  ) =>
      _execute(
        emit,
        () => _repository.removeMovement(event.movementId),
        removeFailureMessage,
      );

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) =>
      _execute(emit, _repository.clearMovements, clearFailureMessage);

  /// Reto 4: solo tiene sentido si ya hay una lista; si no, se ignora.
  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(filter: event.filter));
    }
  }

  Future<void> _execute(
    Emitter<MovementsState> emit,
    Future<WalletSummary> Function() operation,
    String failureMessage,
  ) async {
    if (emit.isDone) return;
    // Ultimo Ready valido (sin la bandera de guardado) para conservar filtro
    // y lista si la operacion falla.
    final previous = state.readyOrPrevious?.copyWith(isSaving: false);
    try {
      final summary = await operation();
      if (emit.isDone) return;
      emit(MovementsReady(
        summary,
        filter: previous?.filter ?? MovementFilter.all,
      ));
    } on Exception {
      if (emit.isDone) return;
      emit(MovementsFailure(failureMessage, previous: previous));
    }
  }
}
