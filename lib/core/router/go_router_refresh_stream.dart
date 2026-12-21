import 'dart:async';

import 'package:flutter/foundation.dart';

/// Convierte un [Stream] (el del AuthBloc) en un [Listenable] para que
/// `GoRouter.refreshListenable` reevalúe el guardián en cada emisión.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}