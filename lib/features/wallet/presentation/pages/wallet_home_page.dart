import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/state/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/state/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

/// Pantalla principal de Wallet UNSAAC.
///
/// No contiene lógica de negocio: traduce estados del [MovementsBloc] a vistas
/// y envía eventos cuando el usuario actúa. El [MovementsBloc] se crea en
/// `app.dart`; aquí solo se crea el estado de privacidad.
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
      // La pantalla solo traduce estados a vistas (switch exhaustivo).
      body: BlocBuilder<MovementsBloc, MovementsState>(
        builder: (context, state) {
          return switch (state) {
            MovementsInitial _ || MovementsLoading _ => const Center(
              child: CircularProgressIndicator(),
            ),
            MovementsFailure(:final message) => _ErrorView(
              message: message,
              onRetry: () =>
                  context.read<MovementsBloc>().add(const MovementsStarted()),
            ),
            MovementsReady(:final summary) =>
              BlocBuilder<PrivacyCubit, PrivacyState>(
                builder: (context, privacy) => ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    BalanceCard(
                      summary: summary,
                      hideBalance: privacy.balanceHidden,
                      onTogglePrivacy: () =>
                          context.read<PrivacyCubit>().toggle(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                _addDemo(context, MovementType.income),
                            icon: const Icon(Icons.add),
                            label: const Text('Ingreso'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _addDemo(context, MovementType.expense),
                            icon: const Icon(Icons.remove),
                            label: const Text('Egreso'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (summary.isEmpty)
                      const _EmptyView()
                    else
                      for (final m in summary.movements) ...[
                        MovementTile(
                          movement: m,
                          hideAmount: privacy.balanceHidden,
                          onDelete: () => context.read<MovementsBloc>().add(
                            MovementRemoved(m.id),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    const SizedBox(height: 12),
                    FirebaseStatusCard(status: firebaseStatus),
                  ],
                ),
              ),
          };
        },
      ),
    );
  }

  /// Envía un alta de demostración. El id usa microsegundos para no repetirse.
  void _addDemo(BuildContext context, MovementType type) {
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

  /// Pide confirmación y, si el usuario acepta, envía MovementsCleared.
  /// El bloc se lee antes del `await` para no usar el contexto después de
  /// una espera asíncrona.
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

/// Estado vacío: el historial no tiene movimientos.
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

/// Vista de error con botón Reintentar.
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
