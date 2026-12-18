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

/// El resumen está disponible. Guarda el resumen, no la lista suelta:
/// los totales se calculan en el dominio.
final class MovementsReady extends MovementsState {
  const MovementsReady(this.summary);

  final WalletSummary summary;

  @override
  List<Object?> get props => [summary];
}

/// La última operación falló. Guarda un mensaje, no la excepción.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
