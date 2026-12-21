import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Papelera: lista los movimientos eliminados y permite restaurarlos o
/// eliminarlos definitivamente.
class TrashPage extends StatelessWidget {
  const TrashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Papelera')),
      body: BlocBuilder<MovementsBloc, MovementsState>(
        builder: (context, state) {
          final summary = switch (state) {
            MovementsReady(:final summary) => summary,
            MovementsFailure(:final summary) => summary,
            _ => null,
          };
          if (summary == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final trashed = summary.trashed;
          if (trashed.isEmpty) {
            return const Center(
              key: Key('trash_empty'),
              child: Text('La papelera está vacía.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: trashed.length,
            itemBuilder: (context, index) {
              final m = trashed[index];
              return Card(
                key: ValueKey('trash_${m.id}'),
                child: ListTile(
                  title: Text(m.title),
                  subtitle: Text(m.category),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        key: Key('restore_${m.id}'),
                        onPressed: () => context.read<MovementsBloc>().add(
                          MovementRestored(m.id),
                        ),
                        child: const Text('Restaurar'),
                      ),
                      IconButton(
                        key: Key('purge_${m.id}'),
                        tooltip: 'Eliminar definitivamente',
                        icon: const Icon(Icons.delete_forever_outlined),
                        onPressed: () => _confirmPurge(context, m),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmPurge(BuildContext context, Movement movement) async {
    final bloc = context.read<MovementsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar definitivamente?'),
        content: Text(
          'Se eliminará «${movement.title}» para siempre. '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if ((confirmed ?? false) && context.mounted) {
      bloc.add(MovementRemoved(movement.id));
    }
  }
}
