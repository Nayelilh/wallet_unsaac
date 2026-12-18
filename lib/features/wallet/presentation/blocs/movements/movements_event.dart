import 'package:equatable/equatable.dart';

import '../../../domain/entities/movement.dart';
import 'movements_state.dart';

/// Intenciones del flujo de movimientos (jerarquia cerrada).
sealed class MovementsEvent extends Equatable {
  const MovementsEvent();

  @override
  List<Object?> get props => const [];
}

/// Al abrir la pantalla o al reintentar una carga.
final class MovementsStarted extends MovementsEvent {
  const MovementsStarted();
}

/// Cuando el usuario confirma un alta.
final class MovementAdded extends MovementsEvent {
  const MovementAdded(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

/// Cuando el usuario elimina un movimiento (solo el identificador).
final class MovementRemoved extends MovementsEvent {
  const MovementRemoved(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Cuando el usuario confirma el vaciado del historial.
final class MovementsCleared extends MovementsEvent {
  const MovementsCleared();
}

/// Reemplaza un movimiento editado (Reto 1). Lleva el movimiento completo;
/// el id se conserva para que el repositorio lo reemplace en su posición.
final class MovementUpdated extends MovementsEvent {
  const MovementUpdated(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

/// Reto 4: cambio de filtro (estado de presentacion, no de dominio).
final class MovementsFilterChanged extends MovementsEvent {
  const MovementsFilterChanged(this.filter);

  final MovementFilter filter;

  @override
  List<Object?> get props => [filter];
}
