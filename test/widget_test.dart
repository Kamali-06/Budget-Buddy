// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:budget_buddy/main.dart';
import 'package:budget_buddy/models/transaction_model.dart';
import 'package:budget_buddy/providers/theme_provider.dart';
import 'package:budget_buddy/providers/budget_provider.dart';
import 'package:budget_buddy/providers/category_provider.dart';
import 'package:budget_buddy/providers/transaction_provider.dart';
import 'package:budget_buddy/services/transaction_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeTransactionRepository implements TransactionRepository {
  @override
  Future<void> add(TransactionModel transaction) async {}

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> update(TransactionModel transaction) async {}

  @override
  Stream<List<TransactionModel>> watchTransactions() =>
      Stream.value(const <TransactionModel>[]);
}

void main() {
  testWidgets('BudgetBuddyApp renders with providers', (tester) async {
    final repository = _FakeTransactionRepository();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<TransactionRepository>.value(value: repository),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(
            create: (_) =>
                TransactionProvider(repository: repository)..bootstrap(),
          ),
          // Extra providers used by HomeScreen in the real app
          ChangeNotifierProvider(create: (_) => CategoryProvider()),
          ChangeNotifierProvider(create: (_) => BudgetProvider()),
        ],
        child: const BudgetBuddyApp(),
      ),
    );

    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
