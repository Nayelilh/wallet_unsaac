import 'package:equatable/equatable.dart';

import '../../../domain/entities/movement.dart';
import '../../../domain/entities/wallet_summary.dart';

/// Reto 4: el filtro pertenece a la presentacion, no al dominio.
enum MovementFilter {
  all,
  income,
  expense;

  List<Movement> apply(List<Movement> movements) => switch (this) {
        MovementFilter.all => movements,
        MovementFilter.income =>
          movements.where((m) => m.type == MovementType.income).toList(),
        MovementFilter.expense =>
          movements.where((m) => m.type == MovementType.expense).toList(),
      };
}

sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
}

final class MovementsInitial extends MovementsState {
  const MovementsInitial();
}

final class MovementsLoading extends MovementsState {
  const MovementsLoading();
}

/// Reto 2: [isSaving] y [copyWith]. Reto 4: [filter] y [visibleMovements].
final class MovementsReady extends MovementsState {
  const MovementsReady(
    this.summary, {
    this.isSaving = false,
    this.filter = MovementFilter.all,
  });

  final WalletSummary summary;
  final bool isSaving;
  final MovementFilter filter;

  /// Derivado: no se guarda, se calcula.
  List<Movement> get visibleMovements => filter.apply(summary.movements);

  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    MovementFilter? filter,
  }) =>
      MovementsReady(
        summary ?? this.summary,
        isSaving: isSaving ?? this.isSaving,
        filter: filter ?? this.filter,
      );

  @override
  List<Object?> get props => [summary, isSaving, filter];
}

/// Reto 3: [previous] conserva la ultima lista valida para que un fallo de
/// alta/baja NO oculte la lista. Si es null (fallo de carga inicial), la
/// pantalla muestra la vista de error completa.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message, {this.previous});

  final String message;
  final MovementsReady? previous;

  @override
  List<Object?> get props => [message, previous];
}

extension MovementsStateX on MovementsState {
  /// El estado Ready vigente, o el que se conserva dentro de un Failure.
  MovementsReady? get readyOrPrevious => switch (this) {
        final MovementsReady ready => ready,
        final MovementsFailure failure => failure.previous,
        _ => null,
      };
}
