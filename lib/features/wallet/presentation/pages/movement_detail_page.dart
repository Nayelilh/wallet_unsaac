import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Detalle de un movimiento. Recibe el `id` de la ruta `/movement/:id` y lo
/// busca en [MovementsBloc]; si no existe muestra un estado vacío con salida.
class MovementDetailPage extends StatelessWidget {
  const MovementDetailPage({super.key, required this.movementId});

  final String movementId;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRouteNames.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del movimiento'),
        leading: BackButton(onPressed: () => _back(context)),
      ),
      body: BlocBuilder<MovementsBloc, MovementsState>(
        builder: (context, state) {
          if (state is MovementsInitial || state is MovementsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final List<Movement> movements = switch (state) {
            MovementsReady s => s.summary.movements,
            MovementsFailure s => s.summary?.movements ?? const <Movement>[],
            _ => const <Movement>[],
          };
          Movement? movement;
          for (final m in movements) {
            if (m.id == movementId) {
              movement = m;
              break;
            }
          }
          if (movement == null) {
            return _NotFound(id: movementId, onBack: () => _back(context));
          }
          return _DetailBody(movement: movement);
        },
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.movement});

  final Movement movement;

  @override
  Widget build(BuildContext context) {
    final sign = movement.isIncome ? '+' : '-';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(title: const Text('Título'), subtitle: Text(movement.title)),
              ListTile(
                  title: const Text('Categoría'),
                  subtitle: Text(movement.category)),
              ListTile(
                title: const Text('Importe'),
                subtitle:
                    Text('$sign ${MoneyFormat.soles(movement.amount)}'),
              ),
              ListTile(
                title: const Text('Tipo'),
                subtitle: Text(movement.isIncome ? 'Ingreso' : 'Egreso'),
              ),
              ListTile(
                title: const Text('Fecha'),
                subtitle: Text(formatShortDate(movement.date)),
              ),
              ListTile(
                title: const Text('Identificador'),
                subtitle: Text(movement.id),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.id, required this.onBack});

  final String id;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off, size: 56),
          const SizedBox(height: 12),
          const Text('No encontramos este movimiento.'),
          const SizedBox(height: 16),
          FilledButton(onPressed: onBack, child: const Text('Volver')),
        ],
      ),
    );
  }
}