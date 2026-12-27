import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/network/api_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/presentation/exchange_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_rate_card.dart';

final _rate = ExchangeRate(
  base: 'USD',
  target: 'PEN',
  rate: 3.7,
  updatedAt: DateTime(2026, 11, 30),
);

Widget _host(Future<ExchangeRate> Function() fetch) {
  return BlocProvider<ExchangeBloc>(
    create: (_) => ExchangeBloc(fetch: fetch),
    child: const MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: ExchangeRateCard())),
    ),
  );
}

void main() {
  testWidgets('consulta y muestra el tipo de cambio con su atribución',
      (tester) async {
    await tester.pumpWidget(_host(() async => _rate));
    await tester.tap(find.byKey(const Key('exchange_request')));
    await tester.pumpAndSettle();
    expect(find.text('US \$ 1 = S/ 3.700'), findsOneWidget);
    expect(
      find.text('Tipos de cambio por ExchangeRate-API'),
      findsOneWidget,
    );
  });

  testWidgets('el error muestra Reintentar', (tester) async {
    await tester.pumpWidget(
      _host(() async => throw const ApiException(ApiFailureReason.server)),
    );
    await tester.tap(find.byKey(const Key('exchange_request')));
    await tester.pumpAndSettle();
    expect(find.text(ApiFailureReason.server.message), findsOneWidget);
    expect(find.byKey(const Key('exchange_retry')), findsOneWidget);
  });
}
