import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/dashboard_style.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Gráfico circular por categoría con porcentaje y leyenda con montos.
/// [onExport] (Reto 3) muestra el botón que copia el resumen como CSV.
class CategoryPieChart extends StatelessWidget {
  const CategoryPieChart({
    super.key,
    required this.categories,
    required this.type,
    this.onExport,
  });

  final List<CategoryTotal> categories;
  final MovementType type;
  final VoidCallback? onExport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = type == MovementType.expense
        ? 'Egresos por categoría'
        : 'Ingresos por categoría';
    if (categories.isEmpty) {
      return ChartEmpty(
        title: title,
        message: 'No hay movimientos de este tipo en el período.',
      );
    }
    final total = categories.fold<double>(0, (sum, c) => sum + c.total);
    final colors = categoryPalette(context, categories.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (onExport != null)
              TextButton.icon(
                key: const Key('dash_export'),
                onPressed: onExport,
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copiar CSV'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 36,
              sections: [
                for (var i = 0; i < categories.length; i++)
                  _section(categories[i], colors[i], total),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < categories.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colors[i],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(categories[i].category)),
                Text(
                  MoneyFormat.soles(categories[i].total),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
      ],
    );
  }

  PieChartSectionData _section(CategoryTotal c, Color color, double total) {
    final percent = total == 0 ? 0.0 : c.total * 100 / total;
    final onColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : Colors.black87;
    return PieChartSectionData(
      value: c.total,
      color: color,
      radius: 56,
      // Los sectores pequeños no llevan etiqueta (la leyenda tiene el monto).
      showTitle: percent >= 8,
      title: '${percent.toStringAsFixed(0)}%',
      titleStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: onColor,
      ),
    );
  }
}
