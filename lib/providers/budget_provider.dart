import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction_model.dart';

// Stores a single monthly budget (total target for the month).
// Remaining is computed as: total - sum(expenses in month as positive values).
class BudgetProvider with ChangeNotifier {
  static const _keyPrefix = 'monthly_budget_'; // + YYYY-MM

  double _currentMonthBudget = 0;
  String? _loadedKey;

  double get currentMonthBudget => _currentMonthBudget;

  // Format key like 2025-10
  static String keyFor(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}';

  Future<void> loadFor(DateTime month) async {
    final prefs = await SharedPreferences.getInstance();
    final k = _keyPrefix + keyFor(month);
    _currentMonthBudget = prefs.getDouble(k) ?? 0;
    _loadedKey = k;
    notifyListeners();
  }

  Future<void> setBudgetFor(DateTime month, double amount) async {
    final prefs = await SharedPreferences.getInstance();
    final k = _keyPrefix + keyFor(month);
    await prefs.setDouble(k, amount);
    if (_loadedKey == k) {
      _currentMonthBudget = amount;
      notifyListeners();
    }
  }

  // Compute remaining from provided list of transactions
  // expenses are negative amounts in TransactionModel
  double remainingForMonth(DateTime anchor, List<TransactionModel> txns) {
    final start = DateTime(anchor.year, anchor.month, 1);
    final next = DateTime(anchor.year, anchor.month + 1, 1);
    final spent = txns
        .where((t) => !t.date.isBefore(start) && t.date.isBefore(next))
        .where((t) => t.amount < 0)
        .fold<double>(0, (s, t) => s + (-t.amount));
    return (_currentMonthBudget - spent).clamp(
      double.negativeInfinity,
      double.infinity,
    );
  }
}
