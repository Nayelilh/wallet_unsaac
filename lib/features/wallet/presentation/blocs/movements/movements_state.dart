import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';

/// Estados exclusivos del flujo: en cada momento hay uno solo.
sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
}

extension MovementQuery on Movement {
  /// Comprueba si el movimiento coincide con el texto de búsqueda.
  bool matchesQuery(String query) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return true;

    final dynamic movement = this;
    final values = <String>[toString()];

    void addValue(Object? value) {
      if (value != null) values.add(value.toString());
    }

    try { addValue(movement.title); } catch (_) {}
    try { addValue(movement.name); } catch (_) {}
    try { addValue(movement.description); } catch (_) {}
    try { addValue(movement.concept); } catch (_) {}
    try { addValue(movement.category); } catch (_) {}
    try { addValue(movement.note); } catch (_) {}
    try { addValue(movement.type); } catch (_) {}
    try { addValue(movement.kind); } catch (_) {}
    try { addValue(movement.amount); } catch (_) {}
    try { addValue(movement.date); } catch (_) {}
    try { addValue(movement.createdAt); } catch (_) {}

    final searchableText = values.join(' ').toLowerCase();
    return searchableText.contains(normalizedQuery);
  }
}

/// Todavía no se pidió la carga.
final class MovementsInitial extends MovementsState {
  const MovementsInitial();
}

/// Carga inicial en curso.
final class MovementsLoading extends MovementsState {
  const MovementsLoading();
}

/// El resumen está disponible. Guarda el resumen, no la lista suelta.
/// [isSaving] (Reto 2) indica que hay un alta en curso: la lista sigue
/// visible y se muestra «Guardando…».
final class MovementsReady extends MovementsState {
  const MovementsReady(
    this.summary, {
    this.isSaving = false,
    this.filter = MovementFilter.all,
    this.query = '',
  });

  final WalletSummary summary;
  final bool isSaving;
  final MovementFilter filter;
  final String query;

  /// Lista que se muestra según el filtro y la búsqueda. El resumen (y por
  /// tanto el saldo) sigue conteniendo todos los movimientos.
  List<Movement> get visibleMovements => List.unmodifiable(
    summary.movements.where(
      (m) => filter.matches(m) && MovementQuery(m).matchesQuery(query),
    ),
  );

  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    MovementFilter? filter,
    String? query,
  }) {
    return MovementsReady(
      summary ?? this.summary,
      isSaving: isSaving ?? this.isSaving,
      filter: filter ?? this.filter,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [summary, isSaving, filter, query];
}

/// La última operación falló. Guarda un mensaje, no la excepción.
/// [summary] (Reto 3) es el último resumen visible: si existe, la pantalla
/// conserva la lista y avisa con un SnackBar; si es null (falló la carga
/// inicial), muestra la vista de error completa.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message, {this.summary});

  final String message;
  final WalletSummary? summary;

  @override
  List<Object?> get props => [message, summary];
}
