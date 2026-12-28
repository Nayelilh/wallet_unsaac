import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

Movement dashMovement(
  String id,
  String category,
  double amount,
  MovementType type,
  int year,
  int month,
  int day, {
  DateTime? deletedAt,
}) =>
    Movement(
      id: id,
      title: 'Mov $id',
      category: category,
      amount: amount,
      type: type,
      date: DateTime(year, month, day),
      deletedAt: deletedAt,
    );

final List<Movement> dashSample = [
  dashMovement('1', 'Trabajo', 1000, MovementType.income, 2026, 10, 5),
  dashMovement('2', 'Vivienda', 400, MovementType.expense, 2026, 10, 6),
  dashMovement('3', 'Alimentación', 100, MovementType.expense, 2026, 10, 20),
  dashMovement('4', 'Beca', 500, MovementType.income, 2026, 11, 3),
  dashMovement('5', 'Transporte', 50, MovementType.expense, 2026, 11, 4),
  dashMovement('6', 'Alimentación', 150, MovementType.expense, 2026, 11, 10),
];

WalletRepository dashRepo([List<Movement>? movements]) =>
    InMemoryWalletRepository(
      latency: Duration.zero,
      movements: movements ?? dashSample,
    );

class FailingWalletRepository implements WalletRepository {
  @override
  Future<WalletSummary> loadSummary() async => throw Exception('fallo');

  @override
  Stream<WalletSummary> watchSummary() => Stream.error(Exception('fallo'));

  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('fallo');

  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw Exception('fallo');

  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('fallo');

  @override
  Future<WalletSummary> clearMovements() async => throw Exception('fallo');
}

Future<MovementsBloc> pumpDashboard(
  WidgetTester tester,
  WalletRepository repository,
) async {
  tester.view.physicalSize = const Size(1000, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final bloc = MovementsBloc(repository: repository)
    ..add(const MovementsStarted());
  addTearDown(() {
    bloc.close();
  });

  await tester.pumpWidget(
    BlocProvider<MovementsBloc>.value(
      value: bloc,
      child: const MaterialApp(home: DashboardPage()),
    ),
  );
  await tester.pumpAndSettle();
  return bloc;
}