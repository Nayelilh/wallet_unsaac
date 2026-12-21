import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this._repository}) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementRemoved>(_onRemoved);
    on<MovementUpdated>(_onUpdated);
    on<MovementsCleared>(_onCleared);
    on<MovementsFilterChanged>(_onFilterChanged);
    on<MovementsSearchChanged>(_onSearchChanged);
    on<MovementTrashed>(_onTrashed);
    on<MovementRestored>(_onRestored);
  }

  final WalletRepository _repository;

  static const loadFailureMessage = 'No se pudieron cargar los movimientos.';
  static const addFailureMessage = 'No se pudo registrar el movimiento.';
  static const removeFailureMessage = 'No se pudo eliminar el movimiento.';
  static const updateFailureMessage = 'No se pudo editar el movimiento.';
  static const clearFailureMessage = 'No se pudo vaciar el historial.';
  static const trashFailureMessage = 'No se pudo mover a la papelera.';
  static const restoreFailureMessage = 'No se pudo restaurar el movimiento.';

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

  /// Filtro activo. Tras un error o una recarga vuelve a «Todos».
  MovementFilter get _currentFilter {
    final current = state;
    return current is MovementsReady ? current.filter : MovementFilter.all;
  }

  /// Texto de búsqueda activo (Reto 2). Se conserva al agregar, editar o eliminar.
  String get _currentQuery {
    final current = state;
    return current is MovementsReady ? current.query : '';
  }

  void _onSearchChanged(
    MovementsSearchChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(query: event.query));
    }
  }

  /// Reto 4: solo cambia el filtro; no llama al repositorio.
  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(filter: event.filter));
    }
  }

  bool _watching = false;

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;
    if (_watching) {
      // Reintentar con el stream ya activo: recarga puntual.
      await _execute(emit, loadFailureMessage, _repository.loadSummary);
      return;
    }
    _watching = true;
    if (_visibleSummary == null) emit(const MovementsLoading());
    await emit.forEach<WalletSummary>(
      _repository.watchSummary(),
      onData: (summary) =>
          MovementsReady(summary, filter: _currentFilter, query: _currentQuery),
      onError: (error, stackTrace) =>
          MovementsFailure(loadFailureMessage, summary: _visibleSummary),
    );
    _watching = false;
  }

  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    final visible = _visibleSummary;
    if (visible != null) {
      emit(
        MovementsReady(
          visible,
          isSaving: true,
          filter: _currentFilter,
          query: _currentQuery,
        ),
      );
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

  Movement? _find(String id) {
    final summary = _visibleSummary;
    if (summary == null) return null;
    for (final movement in summary.movements) {
      if (movement.id == id) return movement;
    }
    return null;
  }

  Future<void> _onTrashed(
    MovementTrashed event,
    Emitter<MovementsState> emit,
  ) async {
    final movement = _find(event.movementId);
    if (movement == null) return;
    await _execute(
      emit,
      trashFailureMessage,
      () => _repository.updateMovement(
        movement.copyWith(deletedAt: DateTime.now()),
      ),
    );
  }

  Future<void> _onRestored(
    MovementRestored event,
    Emitter<MovementsState> emit,
  ) async {
    final movement = _find(event.movementId);
    if (movement == null) return;
    await _execute(
      emit,
      restoreFailureMessage,
      () => _repository.updateMovement(movement.copyWith(clearDeletedAt: true)),
    );
  }

  /// Reto 1: actualización optimista con reversión. La lista cambia de
  /// inmediato; si el repositorio falla, se vuelve al resumen anterior.
  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) async {
    final before = _visibleSummary;
    final exists =
        before?.movements.any((m) => m.id == event.movement.id) ?? false;
    if (before == null || !exists) {
      // Nada que mostrar de inmediato: se comporta como siempre.
      return _execute(
        emit,
        updateFailureMessage,
        () => _repository.updateMovement(event.movement),
      );
    }

    final filter = _currentFilter;
    final query = _currentQuery;
    final optimistic = WalletSummary(
      movements: [
        for (final m in before.movements)
          m.id == event.movement.id ? event.movement : m,
      ],
    );
    emit(
      MovementsReady(optimistic, isSaving: true, filter: filter, query: query),
    );
    try {
      final confirmed = await _repository.updateMovement(event.movement);
      if (emit.isDone) return;
      emit(MovementsReady(confirmed, filter: filter, query: query));
    } on Exception {
      if (emit.isDone) return;
      // Rollback: el Failure lleva el resumen anterior.
      emit(MovementsFailure(updateFailureMessage, summary: before));
    }
  }

  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation, {
    bool showLoading = false,
  }) async {
    if (emit.isDone) return;
    final visible = _visibleSummary;
    final filter = _currentFilter;
    final query = _currentQuery;
    if (showLoading) emit(const MovementsLoading());
    try {
      final summary = await operation();
      if (emit.isDone) return;
      emit(MovementsReady(summary, filter: filter, query: query));
    } on Exception {
      if (emit.isDone) return;
      emit(MovementsFailure(failureMessage, summary: visible));
    }
  }
}
