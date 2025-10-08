import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/budget_provider.dart';
import '../widgets/expense_tile.dart';
import '../widgets/custom_app_bar.dart';
import 'add_expense_screen.dart';
import 'summary_screen.dart';
import 'category_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  static const route = '/';
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final budget = context.watch<BudgetProvider>();
  // Show both today's income and expenses
  final todayIncome = provider.incomeForDate(DateTime.now());
  final todaySpending = provider.expenseForDate(DateTime.now());
    final month = DateTime.now();
    final remaining = budget.remainingForMonth(month, provider.transactions);
    final total = budget.currentMonthBudget;
    final spent = (total - remaining).clamp(0, double.infinity);
    final pctUsed = total > 0 ? (spent / total).clamp(0.0, 1.0) : 0.0;

    // ignore: no_leading_underscores_for_local_identifiers
    Color _budgetColor() {
      if (total <= 0) return Colors.grey;
      if (pctUsed < 0.8) return Colors.green; // safe
      if (pctUsed >= 1.0) return Colors.red; // overspent
      // 80%..100%: interpolate yellow->red
      final t = (pctUsed - 0.8) / 0.2; // 0..1
      return Color.lerp(Colors.yellow, Colors.red, t) ?? Colors.orange;
    }

    return Scaffold(
      appBar: const CustomAppBar(title: 'Budget Buddy'),
      body: Column(
        children: [
          // Monthly Budget Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                title: const Text('Monthly Budget'),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Remaining: ₹${remaining.toStringAsFixed(2)} / Set: ₹${total.toStringAsFixed(2)}',
                      style: TextStyle(color: remaining < 0 ? Colors.red : _budgetColor()),
                    ),
                    const SizedBox(height: 6),
                    if (total > 0)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: pctUsed,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade300,
                          valueColor: AlwaysStoppedAnimation<Color>(_budgetColor()),
                        ),
                      )
                    else
                      const Text('Set your monthly budget to start tracking'),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Set Budget',
                  onPressed: () async {
                    final ctrl = TextEditingController(text: budget.currentMonthBudget == 0 ? '' : budget.currentMonthBudget.toStringAsFixed(2));
                    final value = await showDialog<double>(
                      context: context,
                      builder: (ctx) {
                        return AlertDialog(
                          title: const Text('Set Monthly Budget'),
                          content: TextField(
                            controller: ctrl,
                            autofocus: true,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(hintText: 'Enter amount (₹)'),
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                            FilledButton(
                              onPressed: () {
                                final v = double.tryParse(ctrl.text.trim());
                                if (v == null || v < 0) {
                                  Navigator.pop(ctx);
                                  return;
                                }
                                Navigator.pop(ctx, v);
                              },
                              child: const Text('Save'),
                            ),
                          ],
                        );
                      },
                    );
                    if (value != null) {
                      await budget.setBudgetFor(month, value);
                    }
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Today\'s Stats',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '+₹${todayIncome.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.green,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '-₹${todaySpending.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: provider.transactions.length,
              itemBuilder: (_, i) => ExpenseTile(
                txn: provider.transactions[i],
                onDelete: () =>
                    provider.removeTransaction(provider.transactions[i].id),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AddExpenseScreen.route),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (i) {
          switch (i) {
            case 0:
              // Already on home, do nothing
              break;
            case 1:
              Navigator.pushNamed(context, SummaryScreen.route);
              break;
            case 2:
              Navigator.pushNamed(context, CategoryScreen.route);
              break;
            case 3:
              Navigator.pushNamed(context, SettingsScreen.route);
              break;
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.pie_chart), label: 'Summary'),
          NavigationDestination(icon: Icon(Icons.category), label: 'Categories'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
