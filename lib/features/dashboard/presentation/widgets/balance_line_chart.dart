import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/dashboard_style.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// Saldo acumulado por día (Reto 1). Con menos de dos días no hay línea.
class BalanceLineChart extends StatelessWidget {
  const BalanceLineChart({super.key, required this.points});

  final List<DailyBalance> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const title = 'Saldo acumulado por día';
    if (points.length < 2) {
      return const ChartEmpty(
        key: Key('dash_line_empty'),
        title: title,
        message: 'Se necesitan movimientos en al menos dos días distintos.',
      );
    }

    final values = points.map((p) => p.balance);
    final lo = math.min(0.0, values.reduce(math.min));
    final hi = math.max(0.0, values.reduce(math.max));
    final pad = (hi - lo) == 0 ? 1.0 : (hi - lo) * 0.15;
    final minY = lo < 0 ? lo - pad : 0.0;
    final maxY = hi + pad;
    final step = math.max(1, (points.length / 5).ceil());
    final labelStyle = theme.textTheme.bodySmall;
    final color = theme.colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (points.length - 1).toDouble(),
              minY: minY,
              maxY: maxY,
              gridData: const FlGridData(drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    getTitlesWidget: (value, meta) {
                      if (value == meta.max) return const SizedBox.shrink();
                      return Text(compactAmount(value), style: labelStyle);
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (value != i.toDouble() ||
                          i < 0 ||
                          i >= points.length ||
                          i % step != 0) {
                        return const SizedBox.shrink();
                      }
                      final day = points[i].day;
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '${_two(day.day)}/${_two(day.month)}',
                          style: labelStyle,
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < points.length; i++)
                      FlSpot(i.toDouble(), points[i].balance),
                  ],
                  isCurved: true,
                  preventCurveOverShooting: true,
                  color: color,
                  barWidth: 3,
                  dotData: FlDotData(show: points.length <= 31),
                  belowBarData: BarAreaData(
                    show: true,
                    color: color.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
