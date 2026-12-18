String formatMoney(double value) => 'S/ ${value.toStringAsFixed(2)}';

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
