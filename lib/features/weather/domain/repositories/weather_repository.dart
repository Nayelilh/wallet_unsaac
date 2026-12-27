import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

abstract interface class WeatherRepository {
  Future<Weather> fetchCurrent();
}
