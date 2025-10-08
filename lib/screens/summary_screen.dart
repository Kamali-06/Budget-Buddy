import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../widgets/budget_chart.dart';
import '../widgets/weekly_bar_chart.dart';

class SummaryScreen extends StatefulWidget {
  static const route = '/summary';
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  late DateTime _anchor; // any date in the selected week (Mon-Sun)

  @override
  void initState() {
    super.initState();
    _anchor = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final thisWeekIncome = provider.incomeForWeek(_anchor);
    final thisWeekExpense = provider.expenseForWeek(_anchor);
    final thisWeekNet = thisWeekIncome - thisWeekExpense;

    final prevAnchor = _anchor.subtract(const Duration(days: 7));
    final lastWeekIncome = provider.incomeForWeek(prevAnchor);
    final lastWeekExpense = provider.expenseForWeek(prevAnchor);
    final lastWeekNet = lastWeekIncome - lastWeekExpense;

    final categories = provider.categoryExpenseTotalsForMonth(DateTime.now());

    // Build a weekly pie chart of expenses by category for the selected week
    final monday = _anchor.subtract(Duration(days: (_anchor.weekday - 1)));
    final nextMonday = monday.add(const Duration(days: 7));
    final weeklyCategoryExpense = <String, double>{};
    for (final t in provider.transactions.where((t) => !t.date.isBefore(monday) && t.date.isBefore(nextMonday) && t.amount < 0)) {
      weeklyCategoryExpense[t.category] = (weeklyCategoryExpense[t.category] ?? 0) + (-t.amount);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Summary')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Week: Income vs Expenses', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              IconButton(
                tooltip: 'Pick a date',
                icon: const Icon(Icons.calendar_today),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                    initialDate: _anchor,
                  );
                  if (picked != null) {
                    setState(() => _anchor = DateTime(
                      picked.year,
                      picked.month,
                      picked.day,
                      _anchor.hour,
                      _anchor.minute,
                    ));
                  }
                },
              ),
              IconButton(
                tooltip: 'Previous week',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => _anchor = _anchor.subtract(const Duration(days: 7))),
              ),
              IconButton(
                tooltip: 'Next week',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() => _anchor = _anchor.add(const Duration(days: 7))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          WeeklyIncomeExpenseBarChart(anchor: _anchor),
          const Divider(height: 32),
          _WeekRow(title: 'Selected Week', income: thisWeekIncome, expense: thisWeekExpense, net: thisWeekNet),
          const SizedBox(height: 8),
          _WeekRow(title: 'Last Week', income: lastWeekIncome, expense: lastWeekExpense, net: lastWeekNet),
          const Divider(height: 32),
          const Text('Selected Week - Expenses by Category', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (weeklyCategoryExpense.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No expenses this week')))
          else
            BudgetPieChart(data: weeklyCategoryExpense),
          const Divider(height: 32),
          const Text('This Month Expenses by Category', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (categories.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No data yet'),
              ),
            )
          else
            BudgetPieChart(data: categories),
        ],
      ),
    );
  }
}

class _WeekRow extends StatelessWidget {
  final String title;
  final double income;
  final double expense;
  final double net;
  const _WeekRow({required this.title, required this.income, required this.expense, required this.net});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('Net: ₹${net.toStringAsFixed(2)}', style: TextStyle(color: net >= 0 ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Income: ₹${income.toStringAsFixed(2)}', style: const TextStyle(color: Colors.green)),
            Text('Expenses: ₹${expense.toStringAsFixed(2)}', style: const TextStyle(color: Colors.red)),
          ],
        ),
      ],
    );
  }
}
