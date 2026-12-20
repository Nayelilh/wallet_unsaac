import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Estados exclusivos del flujo: en cada momento hay uno solo.
sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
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
  const MovementsReady(this.summary, {this.isSaving = false});

  final WalletSummary summary;
  final bool isSaving;

  MovementsReady copyWith({WalletSummary? summary, bool? isSaving}) {
    return MovementsReady(
      summary ?? this.summary,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  @override
  List<Object?> get props => [summary, isSaving];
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
