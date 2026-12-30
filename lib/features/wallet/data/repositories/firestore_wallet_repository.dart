import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.waitForSession = true,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final bool waitForSession;

  Future<String> _uid() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    if (!waitForSession) {
      throw StateError('No hay una sesión activa para leer Firestore.');
    }
    final user = await _auth.authStateChanges().firstWhere(
      (candidate) => candidate != null,
    );
    return user!.uid;
  }

  CollectionReference<Map<String, dynamic>> _transactions(String uid) {
    return _firestore.collection('users').doc(uid).collection('transactions');
  }

  Query<Map<String, dynamic>> _ordered(String uid) {
    return _transactions(uid).orderBy('date', descending: true);
  }

  WalletSummary _summary(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final movements = snapshot.docs
        .map(MovementFirestoreMapper.fromSnapshot)
        .toList(growable: false);
    return WalletSummary(movements: movements);
  }

  @override
  Future<WalletSummary> loadSummary() async {
    final uid = await _uid();
    final snapshot = await _ordered(uid).get();
    return _summary(snapshot);
  }

  @override
  Stream<WalletSummary> watchSummary() async* {
    final uid = await _uid();
    yield* _ordered(uid).snapshots().map(_summary);
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    final uid = await _uid();
    final now = DateTime.now();
    await _transactions(
      uid,
    ).doc(movement.id).set({
      ...MovementFirestoreMapper.toMap(movement),
      'createdAt': Timestamp.fromDate(movement.createdAt ?? now),
      'updatedAt': Timestamp.fromDate(now),
      'createdBy': uid,
      'deletedAt': movement.deletedAt == null
          ? null
          : Timestamp.fromDate(movement.deletedAt!),
    });
    return loadSummary();
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    final uid = await _uid();
    await _transactions(uid).doc(movementId).delete();
    return loadSummary();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    final uid = await _uid();
    final data = MovementFirestoreMapper.toMap(movement);
    await _transactions(uid).doc(movement.id).set({
      ...data,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
      'deletedAt': movement.deletedAt == null
          ? null
          : Timestamp.fromDate(movement.deletedAt!),
    }, SetOptions(merge: true));
    return loadSummary();
  }

  @override
  Future<WalletSummary> clearMovements() async {
    final uid = await _uid();
    final snapshot = await _transactions(uid).get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    return loadSummary();
  }
}
