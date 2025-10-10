import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/transaction_model.dart';
import '../services/transaction_repository.dart';
import '../utils/notification_service.dart';

class TransactionProvider with ChangeNotifier {
  TransactionProvider({required TransactionRepository repository})
    : _repository = repository;

  final TransactionRepository _repository;
  final _uuid = const Uuid();
  List<TransactionModel> _transactions = [];
  StreamSubscription<List<TransactionModel>>? _subscription;

  List<TransactionModel> get transactions => _transactions;

  Future<void> bootstrap() async {
    await _subscription?.cancel();
    _subscription = _repository.watchTransactions().listen((txns) {
      _transactions = txns;
      notifyListeners();
    });
  }

  Future<void> addTransaction({
    required String title,
    required double amount,
    required String category,
    required DateTime date,
    String? note,
  }) async {
    try {
      final txn = TransactionModel(
        id: _uuid.v4(),
        title: title,
        amount: amount,
        category: category,
        date: date,
        note: note,
      );
      await _repository.add(txn);
      await NotificationService.instance
          .maybeScheduleDailyWeeklyMonthlySummary();
    } catch (e) {
      // Re-throw the error so it can be caught by the UI
      throw Exception('Failed to add transaction: $e');
    }
  }

  Future<void> removeTransaction(String id) async {
    await _repository.delete(id);
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    await _repository.update(updated);
  }

  double totalForDate(DateTime day) {
    final d0 = DateTime(day.year, day.month, day.day);
    final d1 = d0.add(const Duration(days: 1));
    return _transactions
        .where(
          (t) =>
              t.date.isAfter(d0.subtract(const Duration(microseconds: 1))) &&
              t.date.isBefore(d1),
        )
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double incomeForDate(DateTime day) {
    final d0 = DateTime(day.year, day.month, day.day);
    final d1 = d0.add(const Duration(days: 1));
    return _transactions
        .where(
          (t) =>
              t.amount > 0 &&
              t.date.isAfter(d0.subtract(const Duration(microseconds: 1))) &&
              t.date.isBefore(d1),
        )
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double expenseForDate(DateTime day) {
    final d0 = DateTime(day.year, day.month, day.day);
    final d1 = d0.add(const Duration(days: 1));
    final totalNeg = _transactions
        .where(
          (t) =>
              t.amount < 0 &&
              t.date.isAfter(d0.subtract(const Duration(microseconds: 1))) &&
              t.date.isBefore(d1),
        )
        .fold(0.0, (sum, t) => sum + t.amount);
    return -totalNeg; // return as positive amount spent
  }

  double totalForWeek(DateTime anchor) {
    // Monday-start week
    final monday = anchor.subtract(Duration(days: (anchor.weekday - 1)));
    final nextMonday = monday.add(const Duration(days: 7));
    return _transactions
        .where((t) => !t.date.isBefore(monday) && t.date.isBefore(nextMonday))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double totalForMonth(DateTime anchor) {
    final start = DateTime(anchor.year, anchor.month, 1);
    final next = DateTime(anchor.year, anchor.month + 1, 1);
    return _transactions
        .where((t) => !t.date.isBefore(start) && t.date.isBefore(next))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  Map<String, double> categoryTotalsForMonth(DateTime anchor) {
    final start = DateTime(anchor.year, anchor.month, 1);
    final next = DateTime(anchor.year, anchor.month + 1, 1);
    final map = <String, double>{};
    for (final t in _transactions.where(
      (t) => !t.date.isBefore(start) && t.date.isBefore(next),
    )) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  // Income/Expense breakdown helpers
  double incomeForRange(DateTime start, DateTime end) {
    return _transactions
        .where((t) => !t.date.isBefore(start) && t.date.isBefore(end))
        .where((t) => t.amount > 0)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double expenseForRange(DateTime start, DateTime end) {
    // Return as positive number (sum of absolute negatives)
    return _transactions
        .where((t) => !t.date.isBefore(start) && t.date.isBefore(end))
        .where((t) => t.amount < 0)
        .fold(0.0, (sum, t) => sum + (-t.amount));
  }

  double incomeForWeek(DateTime anchor) {
    final monday = anchor.subtract(Duration(days: (anchor.weekday - 1)));
    final nextMonday = monday.add(const Duration(days: 7));
    return incomeForRange(monday, nextMonday);
  }

  double expenseForWeek(DateTime anchor) {
    final monday = anchor.subtract(Duration(days: (anchor.weekday - 1)));
    final nextMonday = monday.add(const Duration(days: 7));
    return expenseForRange(monday, nextMonday);
  }

  Map<String, double> categoryExpenseTotalsForMonth(DateTime anchor) {
    // Only expenses (negative amounts), return positive values per category
    final start = DateTime(anchor.year, anchor.month, 1);
    final next = DateTime(anchor.year, anchor.month + 1, 1);
    final map = <String, double>{};
    for (final t in _transactions.where(
      (t) => !t.date.isBefore(start) && t.date.isBefore(next) && t.amount < 0,
    )) {
      map[t.category] = (map[t.category] ?? 0) + (-t.amount);
    }
    return map;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
