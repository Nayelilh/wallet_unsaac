import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';

abstract interface class ExchangeRateRepository {
  Future<ExchangeRate> fetchRate();
}
