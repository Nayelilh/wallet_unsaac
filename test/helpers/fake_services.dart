import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/features/exchange/presentation/exchange_bloc.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/presentation/weather_bloc.dart';

/// Provee los blocs de los servicios externos con consultas que fallan sin red,
/// para las pruebas que montan WalletHomePage.
Widget withFakeExternalServices(Widget child) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<WeatherBloc>(
        create: (_) => WeatherBloc(
          fetch: () async => throw const ApiException(ApiFailureReason.network),
        ),
      ),
      BlocProvider<ExchangeBloc>(
        create: (_) => ExchangeBloc(
          fetch: () async => throw const ApiException(ApiFailureReason.network),
        ),
      ),
    ],
    child: child,
  );
}

final sampleWeather = Weather(
  temperatureC: 14.3,
  windKmh: 7.2,
  weatherCode: 3,
  observedAt: DateTime.utc(2026, 11, 30, 16),
);
