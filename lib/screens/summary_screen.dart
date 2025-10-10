// ignore_for_file: deprecated_member_use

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
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
    for (final t in provider.transactions.where(
      (t) =>
          !t.date.isBefore(monday) &&
          t.date.isBefore(nextMonday) &&
          t.amount < 0,
    )) {
      weeklyCategoryExpense[t.category] =
          (weeklyCategoryExpense[t.category] ?? 0) + (-t.amount);
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text(
          'Summary',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.arrow_back, size: 20),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [
                            const Color(0xFF134e5e),
                            const Color(0xFF71b280),
                          ] // Dark teal to green for dark theme
                        : [
                            const Color(0xFF4facfe),
                            const Color(0xFF00f2fe),
                          ], // Blue gradient for light theme
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.analytics_outlined,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Financial Summary',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Track your spending patterns and trends',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Weekly Analysis Card
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Weekly Analysis',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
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
                                setState(
                                  () => _anchor = DateTime(
                                    picked.year,
                                    picked.month,
                                    picked.day,
                                    _anchor.hour,
                                    _anchor.minute,
                                  ),
                                );
                              }
                            },
                          ),
                          IconButton(
                            tooltip: 'Previous week',
                            icon: const Icon(Icons.chevron_left),
                            onPressed: () => setState(
                              () => _anchor = _anchor.subtract(
                                const Duration(days: 7),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next week',
                            icon: const Icon(Icons.chevron_right),
                            onPressed: () => setState(
                              () => _anchor = _anchor.add(
                                const Duration(days: 7),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      WeeklyIncomeExpenseBarChart(anchor: _anchor),
                      const SizedBox(height: 20),
                      _WeekRow(
                        title: 'Selected Week',
                        income: thisWeekIncome,
                        expense: thisWeekExpense,
                        net: thisWeekNet,
                      ),
                      const SizedBox(height: 12),
                      _WeekRow(
                        title: 'Previous Week',
                        income: lastWeekIncome,
                        expense: lastWeekExpense,
                        net: lastWeekNet,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Weekly Category Breakdown
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Weekly Category Breakdown',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (weeklyCategoryExpense.isEmpty)
                        Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.pie_chart_outline,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No expenses this week',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        BudgetPieChart(data: weeklyCategoryExpense),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Monthly Category Breakdown
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Monthly Category Breakdown',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (categories.isEmpty)
                        Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.pie_chart_outline,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No expenses this month',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        BudgetPieChart(data: categories),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekRow extends StatelessWidget {
  final String title;
  final double income;
  final double expense;
  final double net;
  const _WeekRow({
    required this.title,
    required this.income,
    required this.expense,
    required this.net,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              'Net: ₹${net.toStringAsFixed(2)}',
              style: TextStyle(
                color: net >= 0 ? Colors.green : Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Income: ₹${income.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.green),
            ),
            Text(
              'Expenses: ₹${expense.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.red),
            ),
          ],
        ),
      ],
    );
  }
}
