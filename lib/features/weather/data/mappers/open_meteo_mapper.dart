import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Convierte el JSON de Open-Meteo en [Weather], validando cada campo.
abstract final class OpenMeteoMapper {
  static Weather fromJson(Map<String, dynamic> json) {
    final current = json['current'];
    if (current is! Map<String, dynamic>) throw _invalid();
    final temperature = current['temperature_2m'];
    final wind = current['wind_speed_10m'];
    final code = current['weather_code'];
    final time = current['time'];
    if (temperature is! num ||
        wind is! num ||
        code is! num ||
        time is! String) {
      throw _invalid();
    }
    final observedAt = DateTime.tryParse(time);
    if (observedAt == null) throw _invalid();
    return Weather(
      temperatureC: temperature.toDouble(),
      windKmh: wind.toDouble(),
      weatherCode: code.toInt(),
      observedAt: observedAt,
    );
  }

  static ApiException _invalid() =>
      const ApiException(ApiFailureReason.invalidResponse);
}
