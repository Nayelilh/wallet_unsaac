import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/cached_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

final _first = Weather(
  temperatureC: 14.3,
  windKmh: 7.2,
  weatherCode: 3,
  observedAt: DateTime(2026, 11, 30, 16),
);
final _second = Weather(
  temperatureC: 12.0,
  windKmh: 9.0,
  weatherCode: 61,
  observedAt: DateTime(2026, 11, 30, 18),
);

class _FakeRepository implements WeatherRepository {
  _FakeRepository(this.handler);
  final Future<Weather> Function() handler;
  @override
  Future<Weather> fetchCurrent() => handler();
}

void main() {
  group('CachedWeatherRepository', () {
    test('guarda la última respuesta válida', () async {
      final cache = InMemoryWeatherCache();
      final repo = CachedWeatherRepository(
        inner: _FakeRepository(() async => _first),
        cache: cache,
      );
      final result = await repo.fetchCurrent();
      expect(result.isStale, isFalse);
      expect(cache.stored, _first);
    });

    test('si la red falla devuelve el último dato marcado como desactualizado', () async {
      final cache = InMemoryWeatherCache()..stored = _first;
      final repo = CachedWeatherRepository(
        inner: _FakeRepository(
          () async => throw const ApiException(ApiFailureReason.network),
        ),
        cache: cache,
      );
      final result = await repo.fetchCurrent();
      expect(result.isStale, isTrue);
      expect(result.temperatureC, 14.3);
    });

    test('sin caché y con falla se relanza el error', () async {
      final repo = CachedWeatherRepository(
        inner: _FakeRepository(
          () async => throw const ApiException(ApiFailureReason.timeout),
        ),
        cache: InMemoryWeatherCache(),
      );
      await expectLater(
        repo.fetchCurrent(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.reason,
            'reason',
            ApiFailureReason.timeout,
          ),
        ),
      );
    });

    test('un dato nuevo reemplaza al guardado', () async {
      final cache = InMemoryWeatherCache()..stored = _first;
      final repo = CachedWeatherRepository(
        inner: _FakeRepository(() async => _second),
        cache: cache,
      );
      await repo.fetchCurrent();
      expect(cache.stored, _second);
    });
  });

  group('SharedPreferencesWeatherCache', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('guarda y lee el clima', () async {
      final cache = SharedPreferencesWeatherCache();
      expect(await cache.read(), isNull);
      await cache.write(_first);
      expect(await cache.read(), _first);
    });

    test('solo guarda campos del clima (nunca claves)', () async {
      await SharedPreferencesWeatherCache().write(_first);
      final prefs = await SharedPreferences.getInstance();
      final json = jsonDecode(prefs.getString('weather_last_response')!)
          as Map<String, dynamic>;
      expect(json.keys.toSet(), {'t', 'w', 'c', 'o'});
    });
  });
}
