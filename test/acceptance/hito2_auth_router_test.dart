// Suite de aceptación: conserva juntas las verificaciones de AuthBloc,
// rutas protegidas, cierre de sesión y enlaces profundos ya mantenidas en test/.
import '../features/auth/auth_bloc_test.dart' as auth;
import '../navigation_deeplink_test.dart' as deep_links;
import '../navigation_test.dart' as navigation;

void main() {
  auth.main();
  navigation.main();
  deep_links.main();
}
