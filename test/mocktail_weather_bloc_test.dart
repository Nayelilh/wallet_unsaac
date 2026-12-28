import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/core/network/resource_bloc.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/weather_bloc.dart';

class MockWeatherRepository extends Mock implements WeatherRepository {}

final _weather = Weather(
  temperatureC: 14.3,
  windKmh: 7.2,
  weatherCode: 3,
  observedAt: DateTime(2026, 11, 30, 16),
);

void main() {
  late MockWeatherRepository repository;

  setUp(() => repository = MockWeatherRepository());

  WeatherBloc buildBloc() =>
      WeatherBloc(fetch: () => repository.fetchCurrent());

  group('WeatherBloc con repositorio simulado', () {
    blocTest<WeatherBloc, ResourceState<Weather>>(
      'éxito: emite Loading y Ready y consulta una sola vez',
      setUp: () => when(
        () => repository.fetchCurrent(),
      ).thenAnswer((_) async => _weather),
      build: buildBloc,
      act: (bloc) => bloc.add(const ResourceRequested()),
      expect: () => [
        ResourceLoading<Weather>(),
        ResourceReady<Weather>(_weather),
      ],
      verify: (_) => verify(() => repository.fetchCurrent()).called(1),
    );

    blocTest<WeatherBloc, ResourceState<Weather>>(
      'timeout: emite Failure con el motivo y el mensaje',
      setUp: () => when(() => repository.fetchCurrent()).thenAnswer(
        (_) => Future.error(const ApiException(ApiFailureReason.timeout)),
      ),
      build: buildBloc,
      act: (bloc) => bloc.add(const ResourceRequested()),
      expect: () => [
        ResourceLoading<Weather>(),
        ResourceFailure<Weather>(
          ApiFailureReason.timeout,
          ApiFailureReason.timeout.message,
        ),
      ],
    );

    blocTest<WeatherBloc, ResourceState<Weather>>(
      'sin red: Failure de red y el bloc no reintenta por su cuenta',
      setUp: () => when(() => repository.fetchCurrent()).thenAnswer(
        (_) => Future.error(const ApiException(ApiFailureReason.network)),
      ),
      build: buildBloc,
      act: (bloc) => bloc.add(const ResourceRequested()),
      expect: () => [
        ResourceLoading<Weather>(),
        ResourceFailure<Weather>(
          ApiFailureReason.network,
          ApiFailureReason.network.message,
        ),
      ],
      verify: (_) => verify(() => repository.fetchCurrent()).called(1),
    );

    blocTest<WeatherBloc, ResourceState<Weather>>(
      'Reintentar tras un fallo vuelve a consultar (dos llamadas)',
      setUp: () {
        var calls = 0;
        when(() => repository.fetchCurrent()).thenAnswer((_) async {
          calls++;
          if (calls == 1) throw const ApiException(ApiFailureReason.network);
          return _weather;
        });
      },
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const ResourceRequested());
        await bloc.stream.firstWhere((s) => s is ResourceFailure<Weather>);
        bloc.add(const ResourceRetryRequested());
      },
      expect: () => [
        ResourceLoading<Weather>(),
        ResourceFailure<Weather>(
          ApiFailureReason.network,
          ApiFailureReason.network.message,
        ),
        ResourceLoading<Weather>(),
        ResourceReady<Weather>(_weather),
      ],
      verify: (_) => verify(() => repository.fetchCurrent()).called(2),
    );

    blocTest<WeatherBloc, ResourceState<Weather>>(
      'no consulta hasta que el usuario lo pide',
      build: buildBloc,
      expect: () => <ResourceState<Weather>>[],
      verify: (_) => verifyNever(() => repository.fetchCurrent()),
    );

    final completer = Completer<Weather>();
    blocTest<WeatherBloc, ResourceState<Weather>>(
      'una segunda petición mientras carga se ignora',
      setUp: () => when(
        () => repository.fetchCurrent(),
      ).thenAnswer((_) => completer.future),
      build: buildBloc,
      act: (bloc) async {
        bloc.add(const ResourceRequested());
        bloc.add(const ResourceRequested());
        await Future<void>.delayed(Duration.zero);
        completer.complete(_weather);
      },
      expect: () => [
        ResourceLoading<Weather>(),
        ResourceReady<Weather>(_weather),
      ],
      verify: (_) => verify(() => repository.fetchCurrent()).called(1),
    );
  });
}
