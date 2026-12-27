import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/core/network/json_api_client.dart';
import 'package:wallet_unsaac/features/exchange/data/mappers/exchange_rate_mapper.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_rate_repository.dart';

/// Tipo de cambio USD→PEN. Sin clave usa el acceso abierto; con clave
/// (`--dart-define=EXCHANGE_API_KEY=...`) usa el endpoint autenticado y la
/// envía en `Authorization: Bearer`, nunca en la URL.
class ExchangeRateApiRepository implements ExchangeRateRepository {
  ExchangeRateApiRepository({
    required this._client,
    this._baseUrl = ApiConfig.exchangeBaseUrl,
    this._authBaseUrl = ApiConfig.exchangeAuthBaseUrl,
    this._apiKey = ApiConfig.exchangeApiKey,
  });

  final JsonApiClient _client;
  final String _baseUrl;
  final String _authBaseUrl;
  final String _apiKey;

  bool get _authenticated => _apiKey.isNotEmpty;

  @override
  Future<ExchangeRate> fetchRate() async {
    final Map<String, dynamic> json;
    if (_authenticated) {
      json = await _client.getJson(
        Uri.parse(_authBaseUrl).replace(path: '/v6/latest/USD'),
        headers: {'Authorization': 'Bearer $_apiKey'},
      );
    } else {
      json = await _client.getJson(
        Uri.parse(_baseUrl).replace(path: '/v6/latest/USD'),
      );
    }
    return ExchangeRateMapper.fromJson(json, authenticated: _authenticated);
  }
}
