import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';

/// Resumen por categoría en CSV (RFC 4180). Solo exporta datos agregados:
/// nunca títulos, ids, uid, correo ni claves.
abstract final class DashboardCsv {
  static const String header = 'categoria,total,movimientos';

  static String categories(List<CategoryTotal> categories) {
    final lines = [
      header,
      for (final c in categories)
        '${_cell(c.category)},${c.total.toStringAsFixed(2)},${c.count}',
    ];
    return '${lines.join('\r\n')}\r\n';
  }

  static String _cell(String value) {
    var text = value.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    // Una celda que empieza con = + - @ se interpreta como fórmula en Excel.
    if (text.isNotEmpty && '=+-@'.contains(text[0])) text = "'$text";
    if (text.contains(',') || text.contains('"')) {
      text = '"${text.replaceAll('"', '""')}"';
    }
    return text;
  }
}
