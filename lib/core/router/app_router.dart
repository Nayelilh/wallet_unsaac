import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/bloc/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/register_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/splash_page.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';

import 'app_routes.dart';
import 'go_router_refresh_stream.dart';
import 'route_error_page.dart';
import 'shell_scaffold.dart';

/// Tabla de rutas y guardián de sesión. Se crea UNA vez (en un State) y se
/// libera con [dispose].
class AppRouter {
  AppRouter({
    required AuthBloc authBloc,
    required FirebaseStatus firebaseStatus,
  }) : _authBloc = authBloc,
       _refresh = GoRouterRefreshStream(authBloc.stream) {
    router = GoRouter(
      initialLocation: AppRoutes.splash,
      refreshListenable: _refresh,
      redirect: _redirect,
      errorBuilder: (context, state) => const RouteErrorPage(),
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          name: AppRouteNames.splash,
          builder: (context, state) => const SplashPage(),
        ),
        GoRoute(
          path: AppRoutes.login,
          name: AppRouteNames.login,
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: AppRoutes.register,
          name: AppRouteNames.register,
          builder: (context, state) => const RegisterPage(),
        ),
        GoRoute(
          path: AppRoutes.movementDetail,
          name: AppRouteNames.movementDetail,
          builder: (context, state) =>
              MovementDetailPage(movementId: state.pathParameters['id'] ?? ''),
        ),
        GoRoute(
          path: AppRoutes.trash,
          name: AppRouteNames.trash,
          builder: (context, state) => const TrashPage(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              ShellScaffold(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  name: AppRouteNames.home,
                  builder: (context, state) =>
                      WalletHomePage(firebaseStatus: firebaseStatus),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/dashboard',
                  name: 'dashboard',
                  builder: (context, state) => const DashboardPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  name: AppRouteNames.profile,
                  builder: (context, state) => const ProfilePage(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  final AuthBloc _authBloc;
  final GoRouterRefreshStream _refresh;
  late final GoRouter router;

  /// Guardián: traduce el estado de sesión en una ruta efectiva y recuerda
  /// enlaces profundos a movimientos en `from`.
  String? _redirect(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    final isPublic =
        location == AppRoutes.login || location == AppRoutes.register;
    final isSplash = location == AppRoutes.splash;

    return switch (_authBloc.state) {
      AuthInitial() => isSplash ? null : _redirectTo(AppRoutes.splash, state),
      AuthLoading() => null,
      Authenticated() => (isPublic || isSplash) ? _destination(state) : null,
      Unauthenticated() ||
      AuthError() => isPublic ? null : _redirectTo(AppRoutes.login, state),
    };
  }

  String _destination(GoRouterState state) {
    final from = state.uri.queryParameters['from'];
    return (from != null && _isRememberable(from)) ? from : AppRoutes.home;
  }

  String _redirectTo(String target, GoRouterState state) {
    final carried = state.uri.queryParameters['from'];
    final candidate = carried ?? state.uri.toString();
    if (!_isRememberable(candidate)) return target;
    return Uri(path: target, queryParameters: {'from': candidate}).toString();
  }

  bool _isRememberable(String from) {
    final uri = Uri.tryParse(from);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return false;
    return uri.path.startsWith('/movement/');
  }

  void dispose() {
    router.dispose();
    _refresh.dispose();
  }
}
