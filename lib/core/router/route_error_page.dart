import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';

/// Se muestra cuando ninguna ruta coincide. Explica el problema y ofrece
/// salida; no muestra trazas internas.
class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.explore_off_outlined,
                  size: 64, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text('Esta página no existe',
                  style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text(
                'La dirección que abriste no corresponde a ninguna pantalla.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('Volver al inicio'),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutes.login),
                child: const Text('Ir al acceso'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}