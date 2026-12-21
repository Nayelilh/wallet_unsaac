import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';

/// Eventos del flujo de movimientos. Cada evento es una intención.
/// La clase base es `sealed`: el compilador conoce todos los subtipos.
sealed class MovementsEvent extends Equatable {
  const MovementsEvent();

  @override
  List<Object?> get props => const [];
}

/// Pide la carga inicial (también lo usa el botón Reintentar).
final class MovementsStarted extends MovementsEvent {
  const MovementsStarted();
}

/// Registra un movimiento.
final class MovementAdded extends MovementsEvent {
  const MovementAdded(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

/// Elimina un movimiento por id.
final class MovementRemoved extends MovementsEvent {
  const MovementRemoved(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Vacía el historial.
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

/// Cambia el filtro de la lista (Reto 4). El bloc lo ignora si no hay
/// lista visible.
final class MovementsFilterChanged extends MovementsEvent {
  const MovementsFilterChanged(this.filter);

  final MovementFilter filter;

  @override
  List<Object?> get props => [filter];
}

/// Cambia el texto de búsqueda (Reto 2).
final class MovementsSearchChanged extends MovementsEvent {
  const MovementsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Mueve un movimiento a la papelera (borrado lógico).
final class MovementTrashed extends MovementsEvent {
  const MovementTrashed(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Restaura un movimiento de la papelera conservando su id.
final class MovementRestored extends MovementsEvent {
  const MovementRestored(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}
