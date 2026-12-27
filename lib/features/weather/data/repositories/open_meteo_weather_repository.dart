import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/core/network/json_api_client.dart';
import 'package:wallet_unsaac/features/weather/data/mappers/open_meteo_mapper.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository({
    required this._client,
    this._baseUrl = ApiConfig.openMeteoBaseUrl,
  });

  final JsonApiClient _client;
  final String _baseUrl;

  @override
  Future<Weather> fetchCurrent() async {
    final uri = Uri.parse(_baseUrl).replace(
      path: '/v1/forecast',
      queryParameters: {
        'latitude': '${ApiConfig.cuscoLatitude}',
        'longitude': '${ApiConfig.cuscoLongitude}',
        'current': 'temperature_2m,wind_speed_10m,weather_code',
        'timezone': 'auto',
      },
    );
    final json = await _client.getJson(uri);
    return OpenMeteoMapper.fromJson(json);
  }
}
