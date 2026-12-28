import 'package:flutter/material.dart';

const List<String> monthShort = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

const List<String> monthLong = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

Color incomeColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF81C784)
        : const Color(0xFF2E7D32);

Color expenseColor(BuildContext context) => Theme.of(context).colorScheme.error;

List<Color> categoryPalette(BuildContext context, int count) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  final base = HSLColor.fromColor(theme.colorScheme.primary).hue;
  return [
    for (var i = 0; i < count; i++)
      HSLColor.fromAHSL(1, (base + i * 47) % 360, 0.55, dark ? 0.62 : 0.45)
          .toColor(),
  ];
}

String compactAmount(double value) {
  final abs = value.abs();
  final text = abs >= 1000
      ? '${(abs / 1000).toStringAsFixed(abs >= 10000 ? 0 : 1)}k'
      : abs.toStringAsFixed(0);
  return value < 0 ? '-$text' : text;
}

class ChartEmpty extends StatelessWidget {
  const ChartEmpty({super.key, required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
        Row(
          children: [
            Icon(Icons.bar_chart_rounded, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
      ],
    );
  }
}