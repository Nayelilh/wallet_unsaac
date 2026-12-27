import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/core/network/json_api_client.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';

const _okBody =
    '{"latitude":-13.5,"longitude":-71.9,"current":{"time":"2026-11-30T16:00",'
    '"interval":900,"temperature_2m":14.3,"wind_speed_10m":7.2,"weather_code":3}}';

OpenMeteoWeatherRepository _repo(
  Future<http.Response> Function(http.Request) handler, {
  Duration timeout = const Duration(seconds: 1),
}) {
  return OpenMeteoWeatherRepository(
    client: JsonApiClient(client: MockClient(handler), timeout: timeout),
    baseUrl: 'https://api.test',
  );
}

Matcher _failsWith(ApiFailureReason reason) =>
    throwsA(isA<ApiException>().having((e) => e.reason, 'reason', reason));

void main() {
  group('OpenMeteoWeatherRepository', () {
    test('devuelve el clima con una respuesta 200 válida', () async {
      final requests = <Uri>[];
      final repo = _repo((request) async {
        requests.add(request.url);
        return http.Response(_okBody, 200);
      });

      final weather = await repo.fetchCurrent();

      expect(weather.temperatureC, 14.3);
      expect(weather.windKmh, 7.2);
      expect(weather.weatherCode, 3);
      expect(weather.condition, 'Nublado');
      expect(weather.observedAt, DateTime(2026, 11, 30, 16));
      expect(requests.single.path, '/v1/forecast');
      expect(requests.single.queryParameters['timezone'], 'auto');
      expect(requests.single.queryParameters['latitude'], '-13.5319');
    });

    test('un 500 se reintenta una vez y luego tiene éxito', () async {
      var calls = 0;
      final repo = _repo((request) async {
        calls++;
        return calls == 1
            ? http.Response('error', 500)
            : http.Response(_okBody, 200);
      });

      final weather = await repo.fetchCurrent();

      expect(weather.temperatureC, 14.3);
      expect(calls, 2);
    });

    test(
      'un 500 persistente falla con server tras un solo reintento',
      () async {
        var calls = 0;
        final repo = _repo((request) async {
          calls++;
          return http.Response('error', 500);
        });

        await expectLater(
          repo.fetchCurrent(),
          _failsWith(ApiFailureReason.server),
        );
        expect(calls, 2);
      },
    );

    test('un 401 no se reintenta', () async {
      var calls = 0;
      final repo = _repo((request) async {
        calls++;
        return http.Response('{}', 401);
      });

      await expectLater(
        repo.fetchCurrent(),
        _failsWith(ApiFailureReason.unauthorized),
      );
      expect(calls, 1);
    });

    test('un JSON inválido falla con invalidResponse sin reintento', () async {
      var calls = 0;
      final repo = _repo((request) async {
        calls++;
        return http.Response('esto no es json', 200);
      });

      await expectLater(
        repo.fetchCurrent(),
        _failsWith(ApiFailureReason.invalidResponse),
      );
      expect(calls, 1);
    });

    test('un JSON sin el bloque current falla con invalidResponse', () async {
      final repo = _repo((request) async => http.Response('{"x":1}', 200));

      await expectLater(
        repo.fetchCurrent(),
        _failsWith(ApiFailureReason.invalidResponse),
      );
    });

    test('si el servidor no responde a tiempo falla con timeout', () async {
      var calls = 0;
      final repo = _repo((request) async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response(_okBody, 200);
      }, timeout: const Duration(milliseconds: 20));

      await expectLater(
        repo.fetchCurrent(),
        _failsWith(ApiFailureReason.timeout),
      );
      expect(calls, 2);
    });

    test('sin red falla con network', () async {
      var calls = 0;
      final repo = _repo((request) async {
        calls++;
        throw http.ClientException('sin red');
      });

      await expectLater(
        repo.fetchCurrent(),
        _failsWith(ApiFailureReason.network),
      );
      expect(calls, 2);
    });
  });
}
