import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';

/// Raíz de la aplicación.
///
/// Orden obligatorio del árbol:
/// 1. `MultiRepositoryProvider` expone los repositorios.
/// 2. `MultiBlocProvider` crea los blocs; el `create` de [MovementsBloc]
///    lee el repositorio con `context.read`.
/// 3. `BlocBuilder<ThemeCubit>` reconstruye el `MaterialApp` al cambiar el tema.
///
/// `lazy: false` crea el bloc de inmediato y `..add(MovementsStarted())`
/// inicia la carga para evitar un parpadeo de estado inicial.
const _simulate = String.fromEnvironment('SIMULAR_ERROR');

/// Con `--dart-define=SIMULAR_ERROR=lento|alta|carga` usa un repositorio de
/// demostración. Sin la bandera, usa el repositorio en memoria normal.
WalletRepository _buildRepository() {
  final base = InMemoryWalletRepository();
  return switch (_simulate) {
    'lento' => FlakyWalletRepository(base),
    'alta' => FlakyWalletRepository(base, failWrites: 1),
    'carga' => FlakyWalletRepository(base, failLoads: 1),
    _ => base,
  };
}

class WalletApp extends StatelessWidget {
  const WalletApp({
    super.key,
    required this.firebaseStatus,
    required this.themePreferences,
    required this.initialThemeMode,
  });

  final FirebaseStatus firebaseStatus;
  final ThemePreferences themePreferences;
  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<WalletRepository>(create: (_) => _buildRepository()),
        RepositoryProvider<ThemePreferences>.value(value: themePreferences),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<ThemeCubit>(
            create: (_) => ThemeCubit(
              preferences: themePreferences,
              initialMode: initialThemeMode,
            ),
          ),
          BlocProvider<MovementsBloc>(
            lazy: false,
            create: (context) =>
                MovementsBloc(repository: context.read<WalletRepository>())
                  ..add(const MovementsStarted()),
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            return MaterialApp(
              title: 'Wallet UNSAAC',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(seedColor: themeState.seedColor),
              darkTheme: AppTheme.dark(seedColor: themeState.seedColor),
              themeMode: themeState.mode,
              home: WalletHomePage(firebaseStatus: firebaseStatus),
            );
          },
        ),
      ),
    );
  }
}
