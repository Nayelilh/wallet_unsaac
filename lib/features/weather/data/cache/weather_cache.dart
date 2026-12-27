import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Guarda la última respuesta válida del clima. Nunca guarda claves ni
/// credenciales: solo los datos que se muestran.
abstract interface class WeatherCache {
  Future<Weather?> read();
  Future<void> write(Weather weather);
}

class SharedPreferencesWeatherCache implements WeatherCache {
  static const _key = 'weather_last_response';

  @override
  Future<Weather?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return null;
      return Weather(
        temperatureC: (json['t'] as num).toDouble(),
        windKmh: (json['w'] as num).toDouble(),
        weatherCode: (json['c'] as num).toInt(),
        observedAt: DateTime.parse(json['o'] as String),
      );
    } on Object {
      return null; // caché dañada: se ignora
    }
  }

  @override
  Future<void> write(Weather weather) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        't': weather.temperatureC,
        'w': weather.windKmh,
        'c': weather.weatherCode,
        'o': weather.observedAt.toIso8601String(),
      }),
    );
  }
}

/// Caché en memoria para pruebas.
class InMemoryWeatherCache implements WeatherCache {
  Weather? stored;

  @override
  Future<Weather?> read() async => stored;

  @override
  Future<void> write(Weather weather) async => stored = weather;
}
