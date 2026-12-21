/// Rutas (paths) de la aplicación. Evita cadenas sueltas en las pantallas.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String movementDetail = '/movement/:id';
  static const String trash = '/trash';

  /// Ruta concreta del detalle de un movimiento, por ejemplo `/movement/tx-001`.
  static String movementPath(String id) => '/movement/$id';
}

/// Nombres de ruta: se usan con `goNamed` y `pushNamed`.
abstract final class AppRouteNames {
  static const String splash = 'splash';
  static const String login = 'login';
  static const String register = 'register';
  static const String home = 'home';
  static const String profile = 'profile';
  static const String movementDetail = 'movementDetail';
  static const String trash = 'trash';
}
