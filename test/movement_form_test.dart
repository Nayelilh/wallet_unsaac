import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'helpers/fake_services.dart';

class _MemoryThemePreferences implements ThemePreferences {
  ThemeMode? _mode;

  @override
  Future<ThemeMode?> readMode() async => _mode;

  @override
  Future<void> writeMode(ThemeMode mode) async => _mode = mode;
}

/// Monta la pantalla principal con un repositorio vacío y sin latencia.
Future<void> _pumpEmptyWallet(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final bloc = MovementsBloc(
    repository: InMemoryWalletRepository(
      latency: Duration.zero,
      movements: const <Movement>[],
    ),
  )..add(const MovementsStarted());
  addTearDown(() {
    bloc.close();
  });

  await tester.pumpWidget(
    withFakeExternalServices(
      MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(
            create: (_) => ThemeCubit(
              preferences: _MemoryThemePreferences(),
              initialMode: ThemeMode.light,
            ),
          ),
          BlocProvider<MovementsBloc>.value(value: bloc),
        ],
        child: const MaterialApp(
          home: WalletHomePage(firebaseStatus: FirebaseStatus.notConfigured()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el estado vacío se muestra con una acción para crear',
      (tester) async {
    await _pumpEmptyWallet(tester);

    expect(find.byKey(const Key('empty_movements')), findsOneWidget);
    expect(find.byKey(const Key('add_movement')), findsOneWidget);
  });

  testWidgets('el formulario valida los campos obligatorios', (tester) async {
    await _pumpEmptyWallet(tester);

    await tester.tap(find.byKey(const Key('add_movement')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle();

    expect(find.text('Escribe un título.'), findsOneWidget);
    expect(find.text('Escribe una categoría.'), findsOneWidget);
    expect(find.text('Ingresa un monto mayor que 0.'), findsOneWidget);
  });

  testWidgets('el formulario crea una transacción y actualiza la lista',
      (tester) async {
    await _pumpEmptyWallet(tester);

    await tester.tap(find.byKey(const Key('add_movement')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('movement_title')), 'Almuerzo');
    await tester.enterText(
      find.byKey(const Key('movement_category')),
      'Alimentación',
    );
    await tester.enterText(find.byKey(const Key('movement_amount')), '12.50');
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle();

    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.byKey(const Key('empty_movements')), findsNothing);
  });
}