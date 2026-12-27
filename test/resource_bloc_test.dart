import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/core/network/resource_bloc.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

final _weather = Weather(
  temperatureC: 14.3,
  windKmh: 7.2,
  weatherCode: 3,
  observedAt: DateTime(2026, 11, 30, 16),
);

void main() {
  group('ResourceBloc', () {
    test('inicia en ResourceInitial', () {
      final bloc = ResourceBloc<Weather>(fetch: () async => _weather);
      expect(bloc.state, ResourceInitial<Weather>());
      bloc.close();
    });

    blocTest<ResourceBloc<Weather>, ResourceState<Weather>>(
      'éxito: emite Loading y luego Ready',
      build: () => ResourceBloc<Weather>(fetch: () async => _weather),
      act: (bloc) => bloc.add(const ResourceRequested()),
      expect: () => [
        ResourceLoading<Weather>(),
        ResourceReady<Weather>(_weather),
      ],
    );

    blocTest<ResourceBloc<Weather>, ResourceState<Weather>>(
      'falla: emite Loading y Failure con el motivo y el mensaje',
      build: () => ResourceBloc<Weather>(
        fetch: () async => throw const ApiException(ApiFailureReason.timeout),
      ),
      act: (bloc) => bloc.add(const ResourceRequested()),
      expect: () => [
        ResourceLoading<Weather>(),
        ResourceFailure<Weather>(
          ApiFailureReason.timeout,
          ApiFailureReason.timeout.message,
        ),
      ],
    );

    blocTest<ResourceBloc<Weather>, ResourceState<Weather>>(
      'Reintentar vuelve a consultar y se recupera',
      build: () {
        var calls = 0;
        return ResourceBloc<Weather>(
          fetch: () async {
            calls++;
            if (calls == 1) {
              throw const ApiException(ApiFailureReason.network);
            }
            return _weather;
          },
        );
      },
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
    );
  });
}
