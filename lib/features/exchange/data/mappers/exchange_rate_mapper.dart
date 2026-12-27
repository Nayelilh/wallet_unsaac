import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';

/// Convierte el JSON de ExchangeRate-API en [ExchangeRate]. Acepta `rates`
/// (acceso abierto) y `conversion_rates` (con clave).
abstract final class ExchangeRateMapper {
  static ExchangeRate fromJson(
    Map<String, dynamic> json, {
    String target = 'PEN',
    bool authenticated = false,
  }) {
    if (json['result'] != 'success') throw _invalid();
    final base = json['base_code'];
    final rates = json['rates'] ?? json['conversion_rates'];
    final updated = json['time_last_update_unix'];
    if (base is! String || rates is! Map<String, dynamic> || updated is! num) {
      throw _invalid();
    }
    final rate = rates[target];
    if (rate is! num) throw _invalid();
    return ExchangeRate(
      base: base,
      target: target,
      rate: rate.toDouble(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updated.toInt() * 1000),
      authenticated: authenticated,
    );
  }

  static ApiException _invalid() =>
      const ApiException(ApiFailureReason.invalidResponse);
}
