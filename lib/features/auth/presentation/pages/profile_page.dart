import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

/// Identidad de la sesión y cierre de sesión. No navega a mano: envía
/// [AuthLogoutRequested] y el guardián redirige al login.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta')),
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = state is Authenticated ? state.user : null;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 36,
                  child: Text(user?.initial ?? '?',
                      style: const TextStyle(fontSize: 28)),
                ),
                const SizedBox(height: 16),
                Text(user?.label ?? 'Sin sesión',
                    style: Theme.of(context).textTheme.titleMedium),
                if (user != null) Text(user.email),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('logout-button'),
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                    onPressed: () => context
                        .read<AuthBloc>()
                        .add(const AuthLogoutRequested()),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}