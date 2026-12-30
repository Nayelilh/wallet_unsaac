// Agrupa las pruebas de cálculos, comparación, series y estados vacíos del panel.
import '../dashboard_calculator_test.dart' as calculator;
import '../dashboard_comparison_test.dart' as comparison;
import '../dashboard_edge_test.dart' as edge_cases;
import '../dashboard_series_test.dart' as series;

void main() {
  calculator.main();
  comparison.main();
  edge_cases.main();
  series.main();
}
