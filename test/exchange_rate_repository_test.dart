import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/core/network/json_api_client.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/exchange_rate_api_repository.dart';

const _openBody =
    '{"result":"success","base_code":"USD","time_last_update_unix":1700000000,'
    '"rates":{"USD":1,"PEN":3.7}}';

ExchangeRateApiRepository _repo(
  Future<http.Response> Function(http.Request) handler,
) {
  return ExchangeRateApiRepository(
    client: JsonApiClient(client: MockClient(handler)),
    baseUrl: 'https://open.test',
  );
}

Matcher _failsWith(ApiFailureReason reason) => throwsA(
      isA<ApiException>().having((e) => e.reason, 'reason', reason),
    );

void main() {
  group('ExchangeRateApiRepository (acceso abierto)', () {
    test('devuelve la tasa USD→PEN sin enviar credenciales', () async {
      late http.Request seen;
      final repo = _repo((request) async {
        seen = request;
        return http.Response(_openBody, 200);
      });
      final rate = await repo.fetchRate();
      expect(rate.base, 'USD');
      expect(rate.target, 'PEN');
      expect(rate.rate, 3.7);
      expect(rate.authenticated, isFalse);
      expect(
        rate.updatedAt,
        DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
      );
      expect(seen.url.path, '/v6/latest/USD');
      expect(seen.headers.containsKey('Authorization'), isFalse);
    });

    test('una respuesta sin PEN falla con invalidResponse', () async {
      final repo = _repo(
        (request) async => http.Response(
          '{"result":"success","base_code":"USD","time_last_update_unix":1,'
          '"rates":{"USD":1}}',
          200,
        ),
      );
      await expectLater(
        repo.fetchRate(),
        _failsWith(ApiFailureReason.invalidResponse),
      );
    });

    test('result distinto de success falla con invalidResponse', () async {
      final repo = _repo(
        (request) async => http.Response('{"result":"error"}', 200),
      );
      await expectLater(
        repo.fetchRate(),
        _failsWith(ApiFailureReason.invalidResponse),
      );
    });
  });
}
