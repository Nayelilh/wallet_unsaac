import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_router.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/core/network/json_api_client.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/cached_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/weather_bloc.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/exchange_rate_api_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/exchange_bloc.dart';

const _simulate = String.fromEnvironment('SIMULAR_ERROR');

/// Con `--dart-define=SIMULAR_ERROR=lento|alta|carga` usa un repositorio de
/// demostraciÃ³n. Sin la bandera, usa el repositorio en memoria normal.
WalletRepository _buildRepository(FirebaseStatus firebaseStatus) {
  final WalletRepository base = firebaseStatus.isReady
      ? FirestoreWalletRepository()
      : InMemoryWalletRepository();
  return switch (_simulate) {
    'lento' => FlakyWalletRepository(base),
    'alta' => FlakyWalletRepository(base, failWrites: 1),
    'carga' => FlakyWalletRepository(base, failLoads: 1),
    _ => base,
  };
}

WeatherRepository _buildWeatherRepository() =>
    CachedWeatherRepository(
      inner: OpenMeteoWeatherRepository(client: JsonApiClient()),
      cache: SharedPreferencesWeatherCache(),
    );

ExchangeRateRepository _buildExchangeRepository() =>
    ExchangeRateApiRepository(client: JsonApiClient());

/// RaÃ­z de la aplicaciÃ³n.
///
/// Orden del Ã¡rbol: repositorios -> blocs (Theme, Movements, Auth) -> vista
/// con el enrutador. El enrutador depende de [AuthBloc], por eso se crea
/// DEBAJO de los providers y en un State (no en `build`).
class WalletApp extends StatelessWidget {
  const WalletApp({
    super.key,
    required this.authRepository,
    required this.firebaseStatus,
    required this.themePreferences,
    required this.initialThemeMode,
    this.weatherRepository,
    this.exchangeRepository,
  });

  final AuthRepository authRepository;
  final FirebaseStatus firebaseStatus;
  final ThemePreferences themePreferences;
  final ThemeMode initialThemeMode;
  final WeatherRepository? weatherRepository;
  final ExchangeRateRepository? exchangeRepository;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<WalletRepository>(
          create: (_) => _buildRepository(firebaseStatus),
        ),
        RepositoryProvider<ThemePreferences>.value(value: themePreferences),
        RepositoryProvider<AuthRepository>.value(value: authRepository),
        RepositoryProvider<WeatherRepository>(
          create: (_) => weatherRepository ?? _buildWeatherRepository(),
        ),
        RepositoryProvider<ExchangeRateRepository>(
          create: (_) => exchangeRepository ?? _buildExchangeRepository(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(
            create: (_) => ThemeCubit(
              preferences: themePreferences,
              initialMode: initialThemeMode,
            ),
          ),
          BlocProvider<AuthBloc>(
            lazy: false,
            create: (_) => AuthBloc(authRepository)..add(const AuthStarted()),
          ),
          BlocProvider<MovementsBloc>(
            lazy: false,
            create: (context) =>
                MovementsBloc(repository: context.read<WalletRepository>()),
          ),
          BlocProvider<WeatherBloc>(
            create: (context) => WeatherBloc(
              fetch: context.read<WeatherRepository>().fetchCurrent,
            ),
          ),
          BlocProvider<ExchangeBloc>(
            create: (context) => ExchangeBloc(
              fetch: context.read<ExchangeRateRepository>().fetchRate,
            ),
          ),
        ],
        child: _WalletRouterView(firebaseStatus: firebaseStatus),
      ),
    );
  }
}

class _WalletRouterView extends StatefulWidget {
  const _WalletRouterView({required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  State<_WalletRouterView> createState() => _WalletRouterViewState();
}

class _WalletRouterViewState extends State<_WalletRouterView> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(
      authBloc: context.read<AuthBloc>(),
      firebaseStatus: widget.firebaseStatus,
    );
  }

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      // Carga los movimientos al pasar a Authenticated (login o sesiÃ³n
      // restaurada); no antes.
      listenWhen: (previous, current) =>
          current is Authenticated && previous is! Authenticated,
      listener: (context, _) =>
          context.read<MovementsBloc>().add(const MovementsStarted()),
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, themeState) {
          return MaterialApp.router(
            title: 'Wallet UNSAAC',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(seedColor: themeState.seedColor),
            darkTheme: AppTheme.dark(seedColor: themeState.seedColor),
            themeMode: themeState.mode,
            routerConfig: _appRouter.router,
          );
        },
      ),
    );
  }
}


