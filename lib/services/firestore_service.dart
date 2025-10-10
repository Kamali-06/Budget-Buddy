import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transaction_model.dart';
import 'transaction_repository.dart';

class FirestoreTransactionRepository implements TransactionRepository {
  FirestoreTransactionRepository({required this.userId});

  final String userId;

  CollectionReference<Map<String, dynamic>> get _collection => FirebaseFirestore
      .instance
      .collection('users')
      .doc(userId)
      .collection('transactions');

  @override
  Stream<List<TransactionModel>> watchTransactions() {
    return _collection
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    TransactionModel.fromMap({...doc.data(), 'id': doc.id}),
              )
              .toList(),
        );
  }

  @override
  Future<void> add(TransactionModel transaction) async {
    try {
      await _collection.doc(transaction.id).set(transaction.toMap());
    } catch (e) {
      throw Exception('Failed to save transaction to Firestore: $e');
    }
  }

  @override
  Future<void> delete(String id) async {
    await _collection.doc(id).delete();
  }

  @override
  Future<void> update(TransactionModel transaction) async {
    await _collection.doc(transaction.id).set(
      transaction.toMap(),
      SetOptions(merge: true),
    );
  }
}
