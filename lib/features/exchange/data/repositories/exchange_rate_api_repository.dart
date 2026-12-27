import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/core/network/json_api_client.dart';
import 'package:wallet_unsaac/features/exchange/data/mappers/exchange_rate_mapper.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_rate_repository.dart';

class ExchangeRateApiRepository implements ExchangeRateRepository {
  ExchangeRateApiRepository({
    required this._client,
    this._baseUrl = ApiConfig.exchangeBaseUrl,
  });

  final JsonApiClient _client;
  final String _baseUrl;

  @override
  Future<ExchangeRate> fetchRate() async {
    final uri = Uri.parse(_baseUrl).replace(path: '/v6/latest/USD');
    final json = await _client.getJson(uri);
    return ExchangeRateMapper.fromJson(json);
  }
}
