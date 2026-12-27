import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Decora un repositorio: guarda cada respuesta válida y, si la consulta
/// falla, devuelve la última guardada marcada como desactualizada.
class CachedWeatherRepository implements WeatherRepository {
  CachedWeatherRepository({required this._inner, required this._cache});

  final WeatherRepository _inner;
  final WeatherCache _cache;

  @override
  Future<Weather> fetchCurrent() async {
    try {
      final weather = await _inner.fetchCurrent();
      try {
        await _cache.write(weather);
      } on Object {
        // Un fallo al guardar no debe convertir una respuesta buena en error.
      }
      return weather;
    } on ApiException {
      final cached = await _cache.read();
      if (cached == null) rethrow;
      return cached.copyWith(isStale: true);
    }
  }
}
