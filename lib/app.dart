import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/theme_cubit.dart';
import 'features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'features/wallet/domain/repositories/wallet_repository.dart';
import 'features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'features/wallet/presentation/blocs/movements/movements_event.dart';
import 'features/wallet/presentation/pages/wallet_home_page.dart';

class WalletApp extends StatelessWidget {
  const WalletApp({super.key, this.repository});

  /// Reto 3: permite inyectar un repositorio (p. ej. uno que falla) en pruebas.
  final WalletRepository? repository;

  @override
  Widget build(BuildContext context) {
    // 1) El repositorio se expone arriba; 2) el bloc lo lee al construirse.
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<WalletRepository>(
          create: (_) => repository ?? InMemoryWalletRepository(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<MovementsBloc>(
            lazy: false,
            create: (context) =>
                MovementsBloc(context.read<WalletRepository>())
                  ..add(const MovementsStarted()),
          ),
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit()),
        ],
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, theme) => MaterialApp(
            title: 'Wallet UNSAAC',
            debugShowCheckedModeBanner: false,
            themeMode: theme.mode,
            theme: ThemeData(
              colorSchemeSeed: const Color(0xFF8B1E2D),
              useMaterial3: true,
            ),
            darkTheme: ThemeData(
              colorSchemeSeed: const Color(0xFF8B1E2D),
              brightness: Brightness.dark,
              useMaterial3: true,
            ),
            home: const WalletHomePage(),
          ),
        ),
      ),
    );
  }
}
