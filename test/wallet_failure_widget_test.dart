import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

/// Carga bien, pero el alta siempre falla. No depende de la red ni de Firebase.
class _AddFailsRepository extends InMemoryWalletRepository {
  _AddFailsRepository() : super(latency: Duration.zero);

  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('alta');
}

void main() {
  testWidgets('un fallo de alta muestra un SnackBar y conserva la lista',
      (tester) async {
    await tester.pumpWidget(WalletApp(repository: _AddFailsRepository()));
    await tester.pumpAndSettle();
    expect(find.byType(MovementTile), findsWidgets);

    await tester.tap(find.text('Ingreso'));
    await tester.pump(); // procesa el evento
    await tester.pump(const Duration(milliseconds: 300)); // anima el SnackBar

    // El SnackBar aparece una sola vez.
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text(MovementsBloc.addFailureMessage), findsOneWidget);
    // La lista sigue visible: no se reemplazo por la vista de error.
    expect(find.byType(MovementTile), findsWidgets);
    expect(find.text('Reintentar carga'), findsNothing);
  });

  testWidgets('la accion Reintentar vuelve a cargar los movimientos',
      (tester) async {
    await tester.pumpWidget(WalletApp(repository: _AddFailsRepository()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ingreso'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.byType(MovementTile), findsWidgets);
  });
}
