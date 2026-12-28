import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/dashboard_style.dart';

/// Egresos del mes más reciente frente al anterior, con flecha y base segura (Reto 2).
class ExpenseComparisonCard extends StatelessWidget {
  const ExpenseComparisonCard({super.key, required this.comparison});

  final ExpenseComparison comparison;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final change = comparison.changePercent;
    final currentMonth = monthLong[comparison.month - 1];
    final previousMonth = monthLong[comparison.previousMonth - 1];

    final (icon, color, badgeText) = switch (change) {
      null => (
          Icons.remove_rounded,
          scheme.onSurfaceVariant,
          'Sin base previa',
        ),
      > 0 => (
          Icons.north_east_rounded,
          expenseColor(context),
          '+${change.toStringAsFixed(1)} %',
        ),
      < 0 => (
          Icons.south_east_rounded,
          incomeColor(context),
          '${change.toStringAsFixed(1)} %',
        ),
      _ => (
          Icons.trending_flat_rounded,
          scheme.onSurfaceVariant,
          '0.0 %',
        ),
    };

    return Card(
      key: const Key('dash_comparison'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Egresos de $currentMonth',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Chip(
                  avatar: Icon(icon, size: 16, color: color),
                  label: Text(badgeText),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Actual: ${MoneyFormat.soles(comparison.current)} · '
              'Anterior: ${MoneyFormat.soles(comparison.previous)}',
              style: theme.textTheme.bodyMedium,
            ),
            if (change == null) ...[
              const SizedBox(height: 6),
              Text(
                'No hubo egresos registrados en $previousMonth (${comparison.previousYear}); '
                'no se calcula porcentaje para evitar división por cero.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}