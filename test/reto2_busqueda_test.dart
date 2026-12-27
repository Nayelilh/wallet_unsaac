import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'helpers/fake_services.dart';

final _sueldo = Movement(
  id: 'a',
  title: 'Sueldo',
  category: 'Trabajo',
  amount: 100,
  type: MovementType.income,
  date: DateTime(2026, 11, 2),
);
final _pasaje = Movement(
  id: 'b',
  title: 'Pasaje',
  category: 'Transporte',
  amount: 20,
  type: MovementType.expense,
  date: DateTime(2026, 11, 3),
);
final _beca = Movement(
  id: 'c',
  title: 'Beca',
  category: 'Beca',
  amount: 50,
  type: MovementType.income,
  date: DateTime(2026, 11, 4),
);

WalletSummary _base() => WalletSummary(movements: [_sueldo, _pasaje]);

WalletRepository _repo() => InMemoryWalletRepository(
  latency: Duration.zero,
  movements: [_sueldo, _pasaje],
);

class _MemoryThemePreferences implements ThemePreferences {
  ThemeMode? _mode;

  @override
  Future<ThemeMode?> readMode() async => _mode;

  @override
  Future<void> writeMode(ThemeMode mode) async => _mode = mode;
}

Future<void> _pumpHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final bloc = MovementsBloc(repository: _repo())
    ..add(const MovementsStarted());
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
  group('Reto 2: búsqueda y filtro', () {
    blocTest<MovementsBloc, MovementsState>(
      'busca por título sin cambiar el saldo',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(const MovementsSearchChanged('sue')),
      expect: () => [MovementsReady(_base(), query: 'sue')],
      verify: (bloc) {
        final ready = bloc.state as MovementsReady;
        expect(ready.visibleMovements.map((m) => m.id), ['a']);
        expect(ready.summary.balance, 80);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'busca por categoría ignorando mayúsculas y espacios',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(const MovementsSearchChanged('  TRANSP ')),
      verify: (bloc) {
        final ready = bloc.state as MovementsReady;
        expect(ready.visibleMovements.map((m) => m.id), ['b']);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'combina el texto con el filtro por tipo',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(
        _base(),
        filter: MovementFilter.expense,
        query: 'sue',
      ),
      verify: (bloc) {
        final ready = bloc.state as MovementsReady;
        expect(ready.visibleMovements, isEmpty); // «Sueldo» es ingreso
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'un texto sin coincidencias no vacía el resumen',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base()),
      act: (bloc) => bloc.add(const MovementsSearchChanged('zzz')),
      verify: (bloc) {
        final ready = bloc.state as MovementsReady;
        expect(ready.visibleMovements, isEmpty);
        expect(ready.summary.isEmpty, isFalse);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'la búsqueda se conserva al agregar un movimiento',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(_base(), query: 'sue'),
      act: (bloc) => bloc.add(MovementAdded(_beca)),
      expect: () => [
        MovementsReady(_base(), isSaving: true, query: 'sue'),
        MovementsReady(
          WalletSummary(movements: [_beca, _sueldo, _pasaje]),
          query: 'sue',
        ),
      ],
    );

    testWidgets('el campo filtra la lista y «zzz» no rompe el estado',
        (tester) async {
      await _pumpHome(tester);
      expect(find.text('Sueldo'), findsOneWidget);
      expect(find.text('Pasaje'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('movement_search')), 'sue');
      await tester.pumpAndSettle();
      expect(find.text('Sueldo'), findsOneWidget);
      expect(find.text('Pasaje'), findsNothing);

      await tester.enterText(find.byKey(const Key('movement_search')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('no_results')), findsOneWidget);
      expect(find.byKey(const Key('empty_movements')), findsNothing);
    });
  });
}