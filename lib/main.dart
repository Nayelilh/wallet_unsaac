import 'package:flutter/material.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_bootstrap.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

/// `true` = modo local (sin Firebase). Cámbialo a `false` cuando Firebase
/// esté configurado con `flutterfire configure`.
const bool useLocalMode = true;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themePreferences = SharedPreferencesThemePreferences();
  final initialThemeMode =
      await themePreferences.readMode() ?? ThemeMode.system;

  final FirebaseStatus firebaseStatus;
  final AuthRepository authRepository;
  if (useLocalMode) {
    firebaseStatus = const FirebaseStatus.notConfigured();
    authRepository = InMemoryAuthRepository();
  } else {
    firebaseStatus = await FirebaseBootstrap.initialize();
    authRepository = firebaseStatus.isReady
        ? FirebaseAuthRepository()
        : InMemoryAuthRepository();
  }

  runApp(
    WalletApp(
      authRepository: authRepository,
      firebaseStatus: firebaseStatus,
      themePreferences: themePreferences,
      initialThemeMode: initialThemeMode,
    ),
  );
}