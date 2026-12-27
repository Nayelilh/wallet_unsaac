import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/core/network/json_api_client.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/exchange_rate_api_repository.dart';

const _keyedBody =
    '{"result":"success","base_code":"USD","time_last_update_unix":1700000000,'
    '"conversion_rates":{"USD":1,"PEN":3.75}}';

ExchangeRateApiRepository _repo(
  Future<http.Response> Function(http.Request) handler,
) {
  return ExchangeRateApiRepository(
    client: JsonApiClient(client: MockClient(handler)),
    baseUrl: 'https://open.test',
    authBaseUrl: 'https://auth.test',
    apiKey: 'k-123',
  );
}

Future<ApiException> _catch(ExchangeRateApiRepository repo) async {
  try {
    await repo.fetchRate();
  } on ApiException catch (error) {
    return error;
  }
  throw StateError('Se esperaba un ApiException');
}

void main() {
  group('Reto 3: servicio autenticado', () {
    test('envía Authorization: Bearer y la clave no va en la URL', () async {
      late http.Request seen;
      final repo = _repo((request) async {
        seen = request;
        return http.Response(_keyedBody, 200);
      });
      final rate = await repo.fetchRate();
      expect(seen.headers['Authorization'], 'Bearer k-123');
      expect(seen.url.host, 'auth.test');
      expect(seen.url.toString(), isNot(contains('k-123')));
      expect(rate.rate, 3.75);
      expect(rate.authenticated, isTrue);
    });

    test('403 invalid-key da un mensaje específico y no se reintenta', () async {
      var calls = 0;
      final repo = _repo((request) async {
        calls++;
        return http.Response(
          '{"result":"error","error-type":"invalid-key"}',
          403,
        );
      });
      final error = await _catch(repo);
      expect(error.reason, ApiFailureReason.forbidden);
      expect(error.message, 'La clave del servicio no es válida.');
      expect(calls, 1);
    });

    test('403 inactive-account explica que la cuenta no está activa', () async {
      final repo = _repo(
        (request) async => http.Response(
          '{"result":"error","error-type":"inactive-account"}',
          403,
        ),
      );
      final error = await _catch(repo);
      expect(error.message, 'La cuenta del servicio no está activa.');
    });

    test('401 da unauthorized y no se reintenta', () async {
      var calls = 0;
      final repo = _repo((request) async {
        calls++;
        return http.Response('{}', 401);
      });
      final error = await _catch(repo);
      expect(error.reason, ApiFailureReason.unauthorized);
      expect(calls, 1);
    });
  });
}
