import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

class _AuthMock extends Mock implements FirebaseAuth {}

class _UserMock extends Mock implements User {}

void main() {
  late FakeFirebaseFirestore firestore;
  late _AuthMock auth;
  late FirestoreWalletRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    auth = _AuthMock();
    final user = _UserMock();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.uid).thenReturn('student-195048');
    repository = FirestoreWalletRepository(firestore: firestore, auth: auth);
  });

  final movement = Movement(
    id: 'local-id',
    title: 'Pasaje',
    category: 'Transporte',
    amount: 8.5,
    type: MovementType.expense,
    date: DateTime(2026, 12, 28),
  );

  group('Hito 3 · FirestoreWalletRepository', () {
    test('crea el documento con id de Firestore y uid del usuario', () async {
      final summary = await repository.addMovement(movement);

      expect(summary.movements, hasLength(1));
      final saved = summary.movements.single;
      expect(saved.id, isNotEmpty);
      expect(saved.id, isNot('local-id'));
      expect(saved.title, 'Pasaje');

      final document = await firestore
          .collection('users')
          .doc('student-195048')
          .collection('transactions')
          .doc(saved.id)
          .get();
      expect(document.exists, isTrue);
      expect(document.data()?['createdBy'], 'student-195048');
      expect(document.data()?['createdAt'], isA<Timestamp>());
    });

    test('carga movimientos ordenados por fecha descendente', () async {
      final transactions = firestore
          .collection('users')
          .doc('student-195048')
          .collection('transactions');
      await transactions.doc('old').set({
        ..._data('Anterior', DateTime(2026, 12, 1)),
        'createdBy': 'student-195048',
      });
      await transactions.doc('new').set({
        ..._data('Reciente', DateTime(2026, 12, 20)),
        'createdBy': 'student-195048',
      });

      final summary = await repository.loadSummary();

      expect(summary.movements.map((item) => item.id), ['new', 'old']);
    });

    test('observa snapshots nuevos tras insertar un movimiento', () async {
      final snapshots = StreamIterator(repository.watchSummary());
      addTearDown(snapshots.cancel);

      expect(await snapshots.moveNext(), isTrue);
      expect(snapshots.current.movements, isEmpty);
      await repository.addMovement(movement);
      expect(await snapshots.moveNext(), isTrue);
      expect(snapshots.current.movements, hasLength(1));
    });

    test(
      'actualiza, elimina y limpia solo transactions del usuario activo',
      () async {
        final transactions = firestore
            .collection('users')
            .doc('student-195048')
            .collection('transactions');
        await transactions.doc('local-id').set({
          ..._data('Original', DateTime(2026, 12, 1)),
          'createdBy': 'student-195048',
        });

        var summary = await repository.updateMovement(
          movement.copyWith(title: 'Editado'),
        );
        expect(summary.movements.single.title, 'Editado');

        summary = await repository.removeMovement('local-id');
        expect(summary.movements, isEmpty);

        await repository.addMovement(movement);
        await repository.addMovement(
          Movement(
            id: 'local-id-2',
            title: 'Almuerzo',
            category: 'Comida',
            amount: 15,
            type: MovementType.expense,
            date: DateTime(2026, 12, 29),
          ),
        );
        summary = await repository.clearMovements();
        expect(summary.movements, isEmpty);
        expect(
          (await firestore
                  .collection('users')
                  .doc('student-195048')
                  .collection('transactions')
                  .get())
              .docs,
          isEmpty,
        );
      },
    );
  });
}

Map<String, Object?> _data(String title, DateTime date) => {
  'title': title,
  'category': 'Varios',
  'amount': 8.5,
  'type': 'expense',
  'date': Timestamp.fromDate(date),
};
