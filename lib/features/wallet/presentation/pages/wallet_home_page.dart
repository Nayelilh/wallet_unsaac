import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/state/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/state/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/edit_movement_dialog.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';

/// Pantalla principal de Wallet UNSAAC. No contiene lógica de negocio:
/// traduce estados del [MovementsBloc] a vistas y envía eventos.
class WalletHomePage extends StatelessWidget {
  const WalletHomePage({super.key, required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PrivacyCubit(),
      child: _WalletHomeView(firebaseStatus: firebaseStatus),
    );
  }
}

class _WalletHomeView extends StatelessWidget {
  const _WalletHomeView({required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mode = context.select((ThemeCubit c) => c.state.mode);
    final (themeIcon, themeTip) = switch (mode) {
      ThemeMode.light => (
        Icons.light_mode_outlined,
        'Tema claro (tocar para oscuro)',
      ),
      ThemeMode.dark => (
        Icons.dark_mode_outlined,
        'Tema oscuro (tocar para sistema)',
      ),
      ThemeMode.system => (
        Icons.brightness_auto_outlined,
        'Tema del sistema (tocar para claro)',
      ),
    };

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Icon(
              Icons.account_balance_wallet_rounded,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            const Text(
              'Wallet UNSAAC',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Color de tema',
            icon: BlocSelector<ThemeCubit, ThemeState, Color>(
              selector: (s) => s.seedColor,
              builder: (_, seed) => Icon(Icons.palette_outlined, color: seed),
            ),
            onPressed: () => _showSeedPicker(context),
          ),
          IconButton(
            tooltip: context.select((PrivacyCubit c) => c.state.balanceHidden)
                ? 'Mostrar importes'
                : 'Ocultar importes',
            icon: Icon(
              context.select((PrivacyCubit c) => c.state.balanceHidden)
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: () => context.read<PrivacyCubit>().toggle(),
          ),
          IconButton(
            tooltip: themeTip,
            icon: Icon(themeIcon),
            onPressed: () => context.read<ThemeCubit>().cycle(),
          ),
          PopupMenuButton<String>(
            tooltip: 'Más opciones',
            onSelected: (value) {
              if (value == 'clear') _confirmClear(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'clear', child: Text('Vaciar historial')),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _WalletBody(firebaseStatus: firebaseStatus),
    );
  }

  /// Envía un alta de demostración. El id usa microsegundos para no repetirse.
  static void _addDemo(BuildContext context, MovementType type) {
    final isIncome = type == MovementType.income;
    final movement = Movement(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: isIncome ? 'Ingreso de demostración' : 'Egreso de demostración',
      category: 'Demostración',
      amount: isIncome ? 150 : 25,
      type: type,
      date: DateTime.now(),
    );
    context.read<MovementsBloc>().add(MovementAdded(movement));
  }

  /// Abre el formulario y envía el evento solo si hubo un cambio real.
  static Future<void> _editMovement(
    BuildContext context,
    Movement movement,
  ) async {
    final bloc = context.read<MovementsBloc>();
    final edited = await showDialog<Movement>(
      context: context,
      builder: (_) => EditMovementDialog(movement: movement),
    );
    if (edited == null || edited == movement) return;
    bloc.add(MovementUpdated(edited));
  }

  Future<void> _confirmClear(BuildContext context) async {
    final bloc = context.read<MovementsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Vaciar historial?'),
        content: const Text(
          'Se eliminarán todos los movimientos de esta sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
    if (confirmed == true) bloc.add(const MovementsCleared());
  }

  void _showSeedPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Color de tema',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (final seed in AppTheme.seeds)
                    BlocSelector<ThemeCubit, ThemeState, Color>(
                      selector: (s) => s.seedColor,
                      builder: (_, active) => _SeedDot(
                        color: seed,
                        selected: seed == active,
                        onTap: () {
                          sheetCtx.read<ThemeCubit>().setSeedColor(seed);
                          Navigator.pop(sheetCtx);
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Traduce el estado del bloc a una vista (switch exhaustivo).
/// Reto 3: el BlocListener muestra el SnackBar; el BlocBuilder dibuja.
class _WalletBody extends StatelessWidget {
  const _WalletBody({required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    return BlocListener<MovementsBloc, MovementsState>(
      listenWhen: (previous, current) =>
          current is MovementsFailure &&
          current.summary != null &&
          previous != current,
      listener: (context, state) {
        final failure = state as MovementsFailure;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(failure.message),
              action: SnackBarAction(
                label: 'Reintentar',
                onPressed: () =>
                    context.read<MovementsBloc>().add(const MovementsStarted()),
              ),
            ),
          );
      },
      child: BlocBuilder<MovementsBloc, MovementsState>(
        // Reto 4: si solo cambió el filtro, no se reconstruye la pantalla
        // (ni la tarjeta de saldo); la lista y el selector se actualizan
        // por sus propios BlocSelector.
        buildWhen: (previous, current) =>
            !(previous is MovementsReady &&
                current is MovementsReady &&
                previous.summary == current.summary &&
                previous.isSaving == current.isSaving &&
                previous.filter != current.filter),
        builder: (context, state) {
          return switch (state) {
            MovementsInitial _ || MovementsLoading _ => const Center(
              child: CircularProgressIndicator(),
            ),
            MovementsFailure(:final message, :final summary) =>
              summary == null
                  ? _ErrorView(
                      message: message,
                      onRetry: () => context.read<MovementsBloc>().add(
                        const MovementsStarted(),
                      ),
                    )
                  : _ReadyContent(
                      summary: summary,
                      isSaving: false,
                      firebaseStatus: firebaseStatus,
                    ),
            MovementsReady(:final summary, :final isSaving) => _ReadyContent(
              summary: summary,
              isSaving: isSaving,
              firebaseStatus: firebaseStatus,
            ),
          };
        },
      ),
    );
  }
}

class _ReadyContent extends StatelessWidget {
  const _ReadyContent({
    required this.summary,
    required this.isSaving,
    required this.firebaseStatus,
  });

  final WalletSummary summary;
  final bool isSaving;
  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PrivacyCubit, PrivacyState>(
      builder: (context, privacy) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          BalanceCard(
            summary: summary,
            hideBalance: privacy.balanceHidden,
            onTogglePrivacy: () => context.read<PrivacyCubit>().toggle(),
          ),
          const SizedBox(height: 16),
          if (isSaving) const _SavingIndicator(),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: isSaving
                      ? null
                      : () => _WalletHomeView._addDemo(
                          context,
                          MovementType.income,
                        ),
                  icon: const Icon(Icons.add),
                  label: const Text('Ingreso'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isSaving
                      ? null
                      : () => _WalletHomeView._addDemo(
                          context,
                          MovementType.expense,
                        ),
                  icon: const Icon(Icons.remove),
                  label: const Text('Egreso'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _FilterBar(),
          const SizedBox(height: 16),
          _MovementList(hideAmount: privacy.balanceHidden),
          const SizedBox(height: 12),
          FirebaseStatusCard(status: firebaseStatus),
        ],
      ),
    );
  }
}

/// Selector Todos / Ingresos / Egresos. Su propio BlocSelector lo mantiene
/// sincronizado con el filtro sin reconstruir el resto de la pantalla.
class _FilterBar extends StatelessWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MovementsBloc, MovementsState, MovementFilter>(
      selector: (state) =>
          state is MovementsReady ? state.filter : MovementFilter.all,
      builder: (context, filter) => SegmentedButton<MovementFilter>(
        segments: const [
          ButtonSegment(
            value: MovementFilter.all,
            label: Text('Todos'),
            tooltip: 'Mostrar todos los movimientos',
          ),
          ButtonSegment(
            value: MovementFilter.income,
            label: Text('Ingresos'),
            tooltip: 'Mostrar solo ingresos',
          ),
          ButtonSegment(
            value: MovementFilter.expense,
            label: Text('Egresos'),
            tooltip: 'Mostrar solo egresos',
          ),
        ],
        selected: {filter},
        onSelectionChanged: (selection) => context.read<MovementsBloc>().add(
          MovementsFilterChanged(selection.first),
        ),
      ),
    );
  }
}

/// Lista filtrada. El BlocSelector devuelve un record (resumen, filtro):
/// los records se comparan por valor, así que solo reconstruye cuando
/// cambia el resumen o el filtro (una lista nueva siempre sería «distinta»).
class _MovementList extends StatelessWidget {
  const _MovementList({required this.hideAmount});

  final bool hideAmount;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      MovementsBloc,
      MovementsState,
      (WalletSummary, MovementFilter)?
    >(
      selector: (state) => switch (state) {
        MovementsReady(:final summary, :final filter) => (summary, filter),
        MovementsFailure(:final summary) =>
          summary == null ? null : (summary, MovementFilter.all),
        _ => null,
      },
      builder: (context, data) {
        if (data == null) return const SizedBox.shrink();
        final (summary, filter) = data;
        if (summary.isEmpty) return const _EmptyView();
        final visible = summary.movements.where(filter.matches).toList();
        if (visible.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('No hay movimientos de este tipo.')),
          );
        }
        return Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Text('${visible.length} de ${summary.movements.length}'),
            ),
            const SizedBox(height: 8),
            for (final m in visible) ...[
              MovementTile(
                movement: m,
                hideAmount: hideAmount,
                onEdit: () => _WalletHomeView._editMovement(context, m),
                onTap: () => context.pushNamed(
                  AppRouteNames.movementDetail,
                  pathParameters: {'id': m.id},
                ),
                onDelete: () =>
                    context.read<MovementsBloc>().add(MovementRemoved(m.id)),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

/// Reto 2: barra lineal y texto. `liveRegion` hace que el lector de pantalla
/// anuncie «Guardando…» sin que el usuario tenga que buscarlo.
class _SavingIndicator extends StatelessWidget {
  const _SavingIndicator();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(),
            SizedBox(height: 4),
            Text('Guardando…'),
          ],
        ),
      ),
    );
  }
}

class _SeedDot extends StatelessWidget {
  const _SeedDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: selected
              ? Border.fromBorderSide(
                  BorderSide(
                    color: Theme.of(context).colorScheme.onSurface,
                    width: 3,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  ),
                )
              : null,
        ),
        child: selected ? const Icon(Icons.check, color: Colors.white) : null,
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          'Todavía no registraste movimientos.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: scheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
