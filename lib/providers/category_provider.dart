import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/constants.dart';

class CategoryProvider with ChangeNotifier {
  static const _prefsKey = 'custom_categories_v1';

  // Backed by prefs; does not include defaults.
  final List<String> _custom = [];

  List<String> get categories => [...defaultCategories, ..._custom];

  CategoryProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefsKey) ?? <String>[];
    _custom
      ..clear()
      ..addAll(saved.where((e) => e.trim().isNotEmpty));
    notifyListeners();
  }

  Future<void> addCategory(String name) async {
    final value = name.trim();
    if (value.isEmpty) return;
    if (defaultCategories.contains(value)) return; // already default
    if (_custom.contains(value)) return; // already added
    _custom.add(value);
    await _persist();
    notifyListeners();
  }

  Future<void> removeCategory(String name) async {
    if (_custom.remove(name)) {
      await _persist();
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, _custom);
  }
}
