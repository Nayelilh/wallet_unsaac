import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/presentation/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

final _weather = Weather(
  temperatureC: 14.3,
  windKmh: 7.2,
  weatherCode: 3,
  observedAt: DateTime(2026, 11, 30, 16),
);

Widget _host(Future<Weather> Function() fetch) {
  return BlocProvider<WeatherBloc>(
    create: (_) => WeatherBloc(fetch: fetch),
    child: const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: WeatherCard())),
    ),
  );
}

void main() {
  testWidgets('muestra el botón, consulta y presenta el clima', (tester) async {
    await tester.pumpWidget(_host(() async => _weather));
    expect(find.byKey(const Key('weather_request')), findsOneWidget);

    await tester.tap(find.byKey(const Key('weather_request')));
    await tester.pumpAndSettle();

    expect(find.text('14.3 °C'), findsOneWidget);
    expect(find.text('Nublado'), findsOneWidget);
  });

  testWidgets('el error muestra el mensaje y Reintentar vuelve a consultar', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(() async {
        calls++;
        if (calls == 1) throw const ApiException(ApiFailureReason.network);
        return _weather;
      }),
    );

    await tester.tap(find.byKey(const Key('weather_request')));
    await tester.pumpAndSettle();
    expect(find.text(ApiFailureReason.network.message), findsOneWidget);

    await tester.tap(find.byKey(const Key('weather_retry')));
    await tester.pumpAndSettle();

    expect(find.text('14.3 °C'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('un dato de caché se marca como desactualizado', (tester) async {
    await tester.pumpWidget(
      _host(() async => _weather.copyWith(isStale: true)),
    );

    await tester.tap(find.byKey(const Key('weather_request')));
    await tester.pumpAndSettle();

    expect(find.text('Desactualizado'), findsOneWidget);
    expect(find.byKey(const Key('weather_stale_retry')), findsOneWidget);
  });
}
