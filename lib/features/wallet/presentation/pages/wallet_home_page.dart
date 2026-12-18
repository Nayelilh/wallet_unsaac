import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/format.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../domain/entities/movement.dart';
import '../../domain/entities/wallet_summary.dart';
import '../blocs/movements/movements_bloc.dart';
import '../blocs/movements/movements_event.dart';
import '../blocs/movements/movements_state.dart';
import '../widgets/movement_tile.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/edit_movement_dialog.dart';

/// Pantalla sin logica de negocio: traduce estados a widgets y envia eventos.
class WalletHomePage extends StatelessWidget {
  const WalletHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Reto 3: BlocListener que reacciona solo a Failure nuevos.
    return BlocListener<MovementsBloc, MovementsState>(
      listenWhen: (previous, current) =>
          current is MovementsFailure && previous != current,
      listener: (context, state) {
        if (state is! MovementsFailure) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(state.message),
              action: SnackBarAction(
                label: 'Reintentar',
                onPressed: () => context
                    .read<MovementsBloc>()
                    .add(const MovementsStarted()),
              ),
            ),
          );
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Wallet UNSAAC'),
          actions: [
            IconButton(
              tooltip: 'Cambiar tema',
              icon: const Icon(Icons.brightness_6),
              onPressed: () => context.read<ThemeCubit>().toggle(),
            ),
            PopupMenuButton<String>(
              tooltip: 'Mas acciones',
              onSelected: (_) => _confirmClear(context),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'clear', child: Text('Vaciar historial')),
              ],
            ),
          ],
        ),
        body: BlocBuilder<MovementsBloc, MovementsState>(
          // Un cambio de filtro no reconstruye la tarjeta de saldo.
          buildWhen: (p, c) {
            if (p is MovementsReady && c is MovementsReady) {
              return p.summary != c.summary || p.isSaving != c.isSaving;
            }
            return true;
          },
          builder: (context, state) => switch (state) {
            MovementsInitial() ||
            MovementsLoading() =>
              const Center(child: CircularProgressIndicator()),
            // Fallo de carga inicial: vista de error. Fallo de alta/baja:
            // la lista se mantiene visible gracias a `previous`.
            MovementsFailure(:final message, :final previous) =>
              previous == null
                  ? _ErrorView(message: message)
                  : _WalletContent(summary: previous.summary, isSaving: false),
            MovementsReady(:final summary, :final isSaving) =>
              _WalletContent(summary: summary, isSaving: isSaving),
          },
        ),
      ),
    );
  }
}

Future<void> _confirmClear(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Vaciar historial'),
      content: const Text('Se eliminaran todos los movimientos. ¿Continuar?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Vaciar'),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    context.read<MovementsBloc>().add(const MovementsCleared());
  }
}

/// Reto 1: formulario minimo (titulo y monto). Devuelve el movimiento editado.
  /// Abre el formulario y envía el evento solo si hubo un cambio real.
  Future<void> _editMovement(BuildContext context, Movement movement) async {
    final bloc = context.read<MovementsBloc>();
    final edited = await showDialog<Movement>(
      context: context,
      builder: (_) => EditMovementDialog(movement: movement),
    );
    if (edited == null || edited == movement) return;
    bloc.add(MovementUpdated(edited));
  }

class _EditMovementDialog extends StatefulWidget {
  const _EditMovementDialog({required this.movement});

  final Movement movement;

  @override
  State<_EditMovementDialog> createState() => _EditMovementDialogState();
}

class _EditMovementDialogState extends State<_EditMovementDialog> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.movement.title);
    _amount =
        TextEditingController(text: widget.movement.amount.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  double? _parseAmount(String? text) =>
      double.tryParse((text ?? '').trim().replaceAll(',', '.'));

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      widget.movement.copyWith(
        title: _title.text.trim(),
        amount: _parseAmount(_amount.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar movimiento'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Titulo'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Ingresa un titulo' : null,
            ),
            TextFormField(
              controller: _amount,
              decoration: const InputDecoration(labelText: 'Monto (S/)'),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final value = _parseAmount(v);
                return (value == null || value <= 0)
                    ? 'Ingresa un monto mayor que cero'
                    : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}

Movement _demoMovement(MovementType type) => Movement(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: type == MovementType.income
          ? 'Ingreso de demostracion'
          : 'Egreso de demostracion',
      category: 'Demo',
      amount: type == MovementType.income ? 50 : 20,
      type: type,
      date: DateTime.now(),
    );

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () =>
                  context.read<MovementsBloc>().add(const MovementsStarted()),
              child: const Text('Reintentar carga'),
            ),
          ],
        ),
      );
}

class _WalletContent extends StatelessWidget {
  const _WalletContent({required this.summary, required this.isSaving});

  final WalletSummary summary;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MovementsBloc>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Hola, estudiante UNSAAC',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Saldo disponible'),
                Text(formatMoney(summary.balance),
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text('Ingresos: ${formatMoney(summary.totalIncome)}  ·  '
                    'Egresos: ${formatMoney(summary.totalExpense)}'),
              ],
            ),
          ),
        ),
        // Reto 2: indicador de guardado sin ocultar la lista.
        if (isSaving) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Guardando…'),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () =>
                    bloc.add(MovementAdded(_demoMovement(MovementType.income))),
                icon: const Icon(Icons.add),
                label: const Text('Ingreso'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => bloc
                    .add(MovementAdded(_demoMovement(MovementType.expense))),
                icon: const Icon(Icons.remove),
                label: const Text('Egreso'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Reto 4: selector de filtro (solo reconstruye cuando cambia el filtro).
        BlocSelector<MovementsBloc, MovementsState, MovementFilter>(
          selector: (state) =>
              state.readyOrPrevious?.filter ?? MovementFilter.all,
          builder: (context, filter) => SegmentedButton<MovementFilter>(
            segments: const [
              ButtonSegment(value: MovementFilter.all, label: Text('Todos')),
              ButtonSegment(
                  value: MovementFilter.income, label: Text('Ingresos')),
              ButtonSegment(
                  value: MovementFilter.expense, label: Text('Egresos')),
            ],
            selected: {filter},
            onSelectionChanged: (s) =>
                bloc.add(MovementsFilterChanged(s.first)),
          ),
        ),
        const SizedBox(height: 12),
        // Reto 4: BlocSelector reconstruye solo la lista. La tupla compara el
        // filtro por valor y la lista por identidad (cambia solo si el repo
        // devuelve una lista nueva).
        BlocSelector<MovementsBloc, MovementsState,
            (MovementFilter, List<Movement>)>(
          selector: (state) {
            final ready = state.readyOrPrevious;
            return ready == null
                ? (MovementFilter.all, const <Movement>[])
                : (ready.filter, ready.summary.movements);
          },
          builder: (context, data) {
            final visible = data.$1.apply(data.$2);
            if (visible.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: Text('No hay movimientos para mostrar.')),
              );
            }
            return Column(
              children: [
                for (final m in visible)
                  MovementTile(
                    key: ValueKey(m.id),
                    movement: m,
                    onDelete: () => bloc.add(MovementRemoved(m.id)),
                    onEdit: () => _editMovement(context, m),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        const Card(
          child: ListTile(
            leading: Icon(Icons.cloud_off),
            title: Text('Firebase: no configurado'),
            subtitle: Text('Modo local. Configuralo antes de la Sesion 3.'),
          ),
        ),
      ],
    );
  }
}
