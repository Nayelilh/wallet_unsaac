import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/core/widgets/service_card.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_csv.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/dashboard_style.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/balance_line_chart.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/category_pie_chart.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/expense_comparison_card.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/widgets/monthly_bar_chart.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

typedef _DashboardComputeInput = (WalletSummary, DashboardFilter);

DashboardData _buildDashboardInIsolate(_DashboardComputeInput input) =>
    DashboardCalculator.build(input.$1, filter: input.$2);

/// Panel con indicadores y gr\u00E1ficas. Lee el mismo [MovementsBloc] de la
/// billetera: no existe una segunda fuente de datos.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Icon(Icons.insights_rounded, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            const Text(
              'Panel',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
          ],
        ),
      ),
      body: BlocBuilder<MovementsBloc, MovementsState>(
        // Solo se reconstruye si camb\u00FAsqueda).
        buildWhen: (previous, current) =>
            previous.runtimeType != current.runtimeType ||
            _summaryOf(previous) != _summaryOf(current),
        builder: (context, state) {
          return switch (state) {
            MovementsInitial _ || MovementsLoading _ => const Center(
              child: CircularProgressIndicator(),
            ),
            MovementsFailure(:final message, :final summary) =>
              summary == null
                  ? _DashboardError(message: message)
                  : _DashboardView(summary: summary),
            MovementsReady(:final summary) => _DashboardView(summary: summary),
          };
        },
      ),
    );
  }
}

WalletSummary? _summaryOf(MovementsState state) => switch (state) {
  MovementsReady(:final summary) => summary,
  MovementsFailure(:final summary) => summary,
  _ => null,
};

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message});

  final String message;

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
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('dash_retry'),
              onPressed: () =>
                  context.read<MovementsBloc>().add(const MovementsStarted()),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardView extends StatefulWidget {
  const _DashboardView({required this.summary});

  final WalletSummary summary;

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  static const _computeThreshold = 10000;

  DashboardFilter _filter = const DashboardFilter();

  Future<void> _exportCsv(DashboardData data) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
      ClipboardData(text: DashboardCsv.categories(data.categories)),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Resumen copiado (${data.categories.length} categorías).',
          ),
        ),
      );
  }

  // Se recalcula solo si cambia el resumen o el filtro.
  DashboardData? _cachedData;
  var _isCalculating = false;
  var _calculationVersion = 0;

  @override
  void initState() {
    super.initState();
    _calculateData();
  }

  @override
  void didUpdateWidget(covariant _DashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.summary != widget.summary) _calculateData();
  }

  void _calculateData() {
    final summary = widget.summary;
    final filter = _filter;
    final version = ++_calculationVersion;

    if (summary.movements.length < _computeThreshold) {
      _cachedData = DashboardCalculator.build(summary, filter: filter);
      _isCalculating = false;
      return;
    }

    _cachedData = null;
    _isCalculating = true;
    unawaited(_calculateInIsolate(summary, filter, version));
  }

  Future<void> _calculateInIsolate(
    WalletSummary summary,
    DashboardFilter filter,
    int version,
  ) async {
    late final DashboardData data;
    try {
      data = await compute(
        _buildDashboardInIsolate,
        (summary, filter),
      );
    } on Object {
      // Keep the panel usable if isolate execution is unavailable.
      data = DashboardCalculator.build(summary, filter: filter);
    }
    if (!mounted || version != _calculationVersion) return;
    setState(() {
      _cachedData = data;
      _isCalculating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.summary.isEmpty) return const _DashboardEmpty();
    final data = _cachedData;
    if (_isCalculating || data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        _FilterBar(
          filter: _filter,
          onChanged: (filter) {
            setState(() => _filter = filter);
            _calculateData();
          },
        ),
        const SizedBox(height: 16),
        _Indicators(data: data),
        const SizedBox(height: 16),
        if (data.isEmpty)
          const Padding(
            key: Key('dash_no_results'),
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('No hay movimientos en este per\u00EDodo.')),
          )
        else ...[
          if (data.comparison != null) ...[
              ExpenseComparisonCard(comparison: data.comparison!),
              const SizedBox(height: 12),
            ],
            _ChartCard(
            child: CategoryPieChart(
              categories: data.categories,
              type: data.categoryType,
              onExport: () => _exportCsv(data),
            ),
          ),
          const SizedBox(height: 12),
          _ChartCard(child: MonthlyBarChart(months: data.months)),
          const SizedBox(height: 12),
          _ChartCard(child: BalanceLineChart(points: data.dailyBalance)),
        ],
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );
}

class _DashboardEmpty extends StatelessWidget {
  const _DashboardEmpty();

  @override
  Widget build(BuildContext context) {
    return Center(
      key: const Key('dash_empty'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insights_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            const Text(
              'A\u00FAn no hay movimientos para mostrar.\nRegistra uno en Billetera.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.tonalIcon(
              key: const Key('dash_go_wallet'),
              onPressed: () => context.goNamed(AppRouteNames.home),
              icon: const Icon(Icons.account_balance_wallet_outlined),
              label: const Text('Ir a Billetera'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.filter, required this.onChanged});

  final DashboardFilter filter;
  final ValueChanged<DashboardFilter> onChanged;

  Future<void> _pickRange(BuildContext context) async {
    final now = DateTime.now();
    final hasRange = filter.from != null && filter.to != null;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: hasRange
          ? DateTimeRange(start: filter.from!, end: filter.to!)
          : null,
    );
    if (picked != null) {
      onChanged(filter.copyWith(from: picked.start, to: picked.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRange = filter.from != null && filter.to != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              key: const Key('dash_type_all'),
              label: const Text('Todos'),
              selected: filter.type == null,
              onSelected: (_) => onChanged(filter.copyWith(clearType: true)),
            ),
            ChoiceChip(
              key: const Key('dash_type_income'),
              label: const Text('Ingresos'),
              selected: filter.type == MovementType.income,
              onSelected: (_) =>
                  onChanged(filter.copyWith(type: MovementType.income)),
            ),
            ChoiceChip(
              key: const Key('dash_type_expense'),
              label: const Text('Egresos'),
              selected: filter.type == MovementType.expense,
              onSelected: (_) =>
                  onChanged(filter.copyWith(type: MovementType.expense)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            OutlinedButton.icon(
              key: const Key('dash_range'),
              onPressed: () => _pickRange(context),
              icon: const Icon(Icons.date_range_rounded),
              label: Text(
                hasRange
                    ? '${formatDay(filter.from!)} \u2013 ${formatDay(filter.to!)}'
                    : 'Rango de fechas',
              ),
            ),
            if (filter.from != null || filter.to != null)
              IconButton(
                key: const Key('dash_clear_range'),
                tooltip: 'Quitar rango',
                icon: const Icon(Icons.close_rounded),
                onPressed: () =>
                    onChanged(filter.copyWith(clearFrom: true, clearTo: true)),
              ),
          ],
        ),
      ],
    );
  }
}

class _Indicators extends StatelessWidget {
  const _Indicators({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _IndicatorCard(
                key: const Key('dash_income'),
                label: 'Ingresos',
                value: MoneyFormat.soles(data.income),
                color: incomeColor(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _IndicatorCard(
                key: const Key('dash_expense'),
                label: 'Egresos',
                value: MoneyFormat.soles(data.expense),
                color: expenseColor(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _IndicatorCard(
                key: const Key('dash_balance'),
                label: 'Saldo',
                value: MoneyFormat.soles(data.balance),
                color: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${data.count} movimientos en el per\u00EDodo',
          key: const Key('dash_count'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _IndicatorCard extends StatelessWidget {
  const _IndicatorCard({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
