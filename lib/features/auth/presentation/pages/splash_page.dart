import 'package:flutter/material.dart';

/// Espera mientras AuthBloc resuelve la sesión. No navega: el guardián la
/// reemplaza cuando el estado de sesión queda decidido.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          label: 'Cargando sesión',
          child: const CircularProgressIndicator(),
        ),
      ),
    );
  }
}
