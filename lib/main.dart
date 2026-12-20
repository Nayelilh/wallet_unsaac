import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'features/auth/data/repositories/firebase_auth_repository.dart';
import 'features/auth/data/repositories/in_memory_auth_repository.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/pages/auth_gate.dart';

const bool useLocalMode = true;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AuthRepository repository;

  if (useLocalMode) {
    repository = InMemoryAuthRepository();
  } else {
    await Firebase.initializeApp();
    repository = FirebaseAuthRepository();
  }

  runApp(WalletApp(repository: repository));
}

class WalletApp extends StatelessWidget {
  const WalletApp({super.key, required this.repository});
  final AuthRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthBloc(repository)..add(const AuthStarted()),
      child: MaterialApp(
        title: 'Wallet UNSAAC',
        theme: ThemeData(colorSchemeSeed: Colors.indigo),
        home: const AuthGate(),
      ),
    );
  }
}
