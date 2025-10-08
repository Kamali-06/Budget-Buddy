/// Legacy placeholder for the SQLite database helper.
///
/// The app now uses Firebase Firestore via
/// [FirestoreTransactionRepository]. This file is
/// retained only to avoid breaking older imports and will throw if used.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Never _unsupported() =>
      throw UnimplementedError('SQLite backend removed. Switch to Firestore.');

  Future<void> get database async => _unsupported();
}
