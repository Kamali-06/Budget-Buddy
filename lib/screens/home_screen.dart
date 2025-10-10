// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/budget_provider.dart';
import '../widgets/expense_tile.dart';
import 'add_expense_screen.dart';
import 'summary_screen.dart';
import 'category_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  static const route = '/';
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime selectedDate = DateTime.now();

  String _getDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(date.year, date.month, date.day);

    if (selectedDay.isAtSameMomentAs(today)) {
      return 'Today\'s';
    } else if (selectedDay.isAtSameMomentAs(
      today.subtract(const Duration(days: 1)),
    )) {
      return 'Yesterday\'s';
    } else if (selectedDay.isAtSameMomentAs(
      today.add(const Duration(days: 1)),
    )) {
      return 'Tomorrow\'s';
    } else {
      return 'Selected Day\'s';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final budget = context.watch<BudgetProvider>();

    // Show income and expenses for the selected date
    final selectedDateIncome = provider.incomeForDate(selectedDate);
    final selectedDateSpending = provider.expenseForDate(selectedDate);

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

    // Filter transactions for the selected date
    final selectedDateTransactions = provider.transactions.where((txn) {
      final txnDate = DateTime(txn.date.year, txn.date.month, txn.date.day);
      final selDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
      );
      return txnDate.isAtSameMomentAs(selDate);
    }).toList();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Budget Buddy',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onBackground,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF8360c3), const Color(0xFF2ebf91)]
                    : [const Color(0xFF667eea), const Color(0xFF764ba2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IconButton(
              onPressed: () =>
                  Navigator.pushNamed(context, AddExpenseScreen.route),
              icon: const Icon(Icons.add, color: Colors.white),
              tooltip: 'Add Expense',
              iconSize: 24,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(
            bottom: 80,
          ), // Space for bottom navigation
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Monthly Budget Card - Modern Design
              Container(
                margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _budgetColor().withOpacity(isDark ? 0.25 : 0.1),
                        _budgetColor().withOpacity(isDark ? 0.15 : 0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _budgetColor().withOpacity(0.4)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Monthly Budget',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: _budgetColor().withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: IconButton(
                                icon: Icon(Icons.edit, color: _budgetColor()),
                                tooltip: 'Set Budget',
                                onPressed: () async {
                                  final ctrl = TextEditingController(
                                    text: budget.currentMonthBudget == 0
                                        ? ''
                                        : budget.currentMonthBudget
                                              .toStringAsFixed(2),
                                  );
                                  final value = await showDialog<double>(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (ctx) {
                                      final isDarkLocal =
                                          Theme.of(ctx).brightness ==
                                          Brightness.dark;
                                      return Dialog(
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        elevation: 0,
                                        backgroundColor: Colors.transparent,
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxHeight:
                                                MediaQuery.of(ctx).size.height *
                                                0.8,
                                            maxWidth:
                                                MediaQuery.of(ctx).size.width *
                                                0.9,
                                          ),
                                          child: Container(
                                            padding: EdgeInsets.all(
                                              MediaQuery.of(ctx).size.width <
                                                      600
                                                  ? 16
                                                  : 24,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Theme.of(
                                                ctx,
                                              ).colorScheme.surface,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Theme.of(ctx)
                                                      .colorScheme
                                                      .shadow
                                                      .withOpacity(0.1),
                                                  blurRadius: 20,
                                                  offset: const Offset(0, 10),
                                                ),
                                              ],
                                            ),
                                            child: SingleChildScrollView(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  // Header
                                                  Container(
                                                    width: double.infinity,
                                                    padding:
                                                        const EdgeInsets.all(
                                                          16,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      gradient: LinearGradient(
                                                        colors: isDarkLocal
                                                            ? [
                                                                const Color(
                                                                  0xFF8360c3,
                                                                ),
                                                                const Color(
                                                                  0xFF2ebf91,
                                                                ),
                                                              ]
                                                            : [
                                                                const Color(
                                                                  0xFF667eea,
                                                                ),
                                                                const Color(
                                                                  0xFF764ba2,
                                                                ),
                                                              ],
                                                        begin:
                                                            Alignment.topLeft,
                                                        end: Alignment
                                                            .bottomRight,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            16,
                                                          ),
                                                    ),
                                                    child: Column(
                                                      children: [
                                                        const Icon(
                                                          Icons
                                                              .account_balance_wallet_outlined,
                                                          color: Colors.white,
                                                          size: 32,
                                                        ),
                                                        const SizedBox(
                                                          height: 8,
                                                        ),
                                                        const Text(
                                                          'Set Monthly Budget',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 18,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Text(
                                                          'Set your spending limit for ${month.month}/${month.year}',
                                                          style: TextStyle(
                                                            color: Colors.white
                                                                .withOpacity(
                                                                  0.8,
                                                                ),
                                                            fontSize: 12,
                                                          ),
                                                          textAlign:
                                                              TextAlign.center,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    height:
                                                        MediaQuery.of(
                                                              ctx,
                                                            ).size.height <
                                                            700
                                                        ? 16
                                                        : 24,
                                                  ),
                                                  // Input
                                                  Container(
                                                    decoration: BoxDecoration(
                                                      color: Theme.of(ctx)
                                                          .colorScheme
                                                          .surfaceVariant
                                                          .withOpacity(0.3),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            16,
                                                          ),
                                                      border: Border.all(
                                                        color: Theme.of(ctx)
                                                            .colorScheme
                                                            .outline
                                                            .withOpacity(0.2),
                                                      ),
                                                    ),
                                                    child: TextField(
                                                      controller: ctrl,
                                                      autofocus: true,
                                                      keyboardType:
                                                          const TextInputType.numberWithOptions(
                                                            decimal: true,
                                                          ),
                                                      style: const TextStyle(
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                      decoration: InputDecoration(
                                                        hintText:
                                                            'Enter amount (₹)',
                                                        hintStyle: TextStyle(
                                                          color: Theme.of(ctx)
                                                              .colorScheme
                                                              .onSurface
                                                              .withOpacity(0.6),
                                                        ),
                                                        border:
                                                            InputBorder.none,
                                                        contentPadding:
                                                            const EdgeInsets.all(
                                                              16,
                                                            ),
                                                        prefixIcon: Icon(
                                                          Icons.currency_rupee,
                                                          color: Theme.of(
                                                            ctx,
                                                          ).colorScheme.primary,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    height:
                                                        MediaQuery.of(
                                                              ctx,
                                                            ).size.height <
                                                            700
                                                        ? 16
                                                        : 24,
                                                  ),
                                                  // Buttons
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: Container(
                                                          decoration: BoxDecoration(
                                                            border: Border.all(
                                                              color:
                                                                  Theme.of(ctx)
                                                                      .colorScheme
                                                                      .outline
                                                                      .withOpacity(
                                                                        0.3,
                                                                      ),
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  12,
                                                                ),
                                                          ),
                                                          child: TextButton(
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                  ctx,
                                                                ),
                                                            child: Text(
                                                              'Cancel',
                                                              style: TextStyle(
                                                                color: Theme.of(ctx)
                                                                    .colorScheme
                                                                    .onSurface
                                                                    .withOpacity(0.7),
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Expanded(
                                                        child: Container(
                                                          decoration: BoxDecoration(
                                                            gradient: LinearGradient(
                                                              colors:
                                                                  isDarkLocal
                                                                  ? [
                                                                      const Color(
                                                                        0xFF8360c3,
                                                                      ),
                                                                      const Color(
                                                                        0xFF2ebf91,
                                                                      ),
                                                                    ]
                                                                  : [
                                                                      const Color(
                                                                        0xFF667eea,
                                                                      ),
                                                                      const Color(
                                                                        0xFF764ba2,
                                                                      ),
                                                                    ],
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  12,
                                                                ),
                                                          ),
                                                          child: ElevatedButton(
                                                            style: ElevatedButton.styleFrom(
                                                              backgroundColor:
                                                                  Colors
                                                                      .transparent,
                                                              shadowColor: Colors
                                                                  .transparent,
                                                              shape: RoundedRectangleBorder(
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      12,
                                                                    ),
                                                              ),
                                                            ),
                                                            onPressed: () {
                                                              final v =
                                                                  double.tryParse(
                                                                    ctrl.text
                                                                        .trim(),
                                                                  );
                                                              if (v == null ||
                                                                  v < 0) {
                                                                Navigator.pop(
                                                                  ctx,
                                                                );
                                                                return;
                                                              }
                                                              Navigator.pop(
                                                                ctx,
                                                                v,
                                                              );
                                                            },
                                                            child: const Padding(
                                                              padding:
                                                                  EdgeInsets.symmetric(
                                                                    vertical:
                                                                        12,
                                                                  ),
                                                              child: Text(
                                                                'Set Budget',
                                                                style: TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                  if (value != null) {
                                    await budget.setBudgetFor(month, value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Spent',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface.withOpacity(0.7),
                                    ),
                                  ),
                                  Text(
                                    '₹${spent.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Remaining',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface.withOpacity(0.7),
                                    ),
                                  ),
                                  Text(
                                    '₹${remaining.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: remaining < 0
                                          ? Colors.red
                                          : Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (total > 0) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: pctUsed,
                              minHeight: 8,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.surfaceVariant,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _budgetColor(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${(pctUsed * 100).toStringAsFixed(1)}% of budget used',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.7),
                            ),
                          ),
                        ] else
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Theme.of(context).colorScheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Set your monthly budget to start tracking',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              // Date Selector Card - Modern Design
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [
                              const Color(0xFF1e3c72),
                              const Color(0xFF2a5298),
                            ] // Dark blue gradient for dark theme
                          : [
                              const Color(0xFFf093fb),
                              const Color(0xFFf5576c),
                            ], // Pink gradient for light theme
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? const Color(0xFF2a5298).withOpacity(0.3)
                            : const Color(0xFFf5576c).withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: IconButton(
                                onPressed: () {
                                  setState(() {
                                    selectedDate = selectedDate.subtract(
                                      const Duration(days: 1),
                                    );
                                  });
                                },
                                icon: const Icon(
                                  Icons.chevron_left,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: selectedDate,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2030),
                                    builder: (context, child) {
                                      return Theme(
                                        data: isDark
                                            ? Theme.of(context).copyWith(
                                                colorScheme:
                                                    const ColorScheme.dark(
                                                      primary: Color(
                                                        0xFF2a5298,
                                                      ),
                                                      onPrimary: Colors.white,
                                                      surface: Color(
                                                        0xFF1e3c72,
                                                      ),
                                                      onSurface: Colors.white,
                                                    ),
                                                dialogBackgroundColor:
                                                    const Color(0xFF122c5a),
                                              )
                                            : Theme.of(context).copyWith(
                                                colorScheme:
                                                    const ColorScheme.light(
                                                      primary: Color(
                                                        0xFFf5576c,
                                                      ),
                                                      onPrimary: Colors.white,
                                                      surface: Colors.white,
                                                      onSurface: Colors.black,
                                                    ),
                                              ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (picked != null) {
                                    setState(() {
                                      selectedDate = picked;
                                    });
                                  }
                                },
                                child: Column(
                                  children: [
                                    Text(
                                      '${_getDateLabel(selectedDate)} Stats',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: IconButton(
                                onPressed: () {
                                  setState(() {
                                    selectedDate = selectedDate.add(
                                      const Duration(days: 1),
                                    );
                                  });
                                },
                                icon: const Icon(
                                  Icons.chevron_right,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.trending_up,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Income',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '₹${selectedDateIncome.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.trending_down,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'Expense',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '₹${selectedDateSpending.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Transactions Section
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text(
                  'Transactions',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onBackground,
                  ),
                ),
              ),
              selectedDateTransactions.isEmpty
                  ? Container(
                      width: double.infinity,
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.outline.withOpacity(0.1),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(
                              context,
                            ).colorScheme.shadow.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isDark
                                    ? [
                                        Colors.blue.shade800.withOpacity(0.3),
                                        Colors.purple.shade800.withOpacity(0.3),
                                      ]
                                    : [
                                        Colors.blue.shade100,
                                        Colors.purple.shade100,
                                      ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Icon(
                              Icons.receipt_long_outlined,
                              size: 48,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'No transactions yet',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No expenses for ${_getDateLabel(selectedDate).toLowerCase()}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: selectedDateTransactions.length,
                        itemBuilder: (_, i) => Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ExpenseTile(
                            txn: selectedDateTransactions[i],
                            onDelete: () => provider.removeTransaction(
                              selectedDateTransactions[i].id,
                            ),
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        height: 65, // Made smaller
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.shadow.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: NavigationBar(
          height: 65, // Made smaller
          selectedIndex: 0,
          onDestinationSelected: (i) {
            if (i == 0) return; // Already on home
            switch (i) {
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
          backgroundColor: Colors.transparent,
          elevation: 0,
          indicatorColor: Theme.of(
            context,
          ).colorScheme.primary.withOpacity(0.2),
          labelBehavior: NavigationDestinationLabelBehavior
              .alwaysHide, // Hide labels to make it smaller
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, size: 22), // Smaller icons
              selectedIcon: Icon(Icons.home, size: 22),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.pie_chart_outline, size: 22),
              selectedIcon: Icon(Icons.pie_chart, size: 22),
              label: 'Summary',
            ),
            NavigationDestination(
              icon: Icon(Icons.category_outlined, size: 22),
              selectedIcon: Icon(Icons.category, size: 22),
              label: 'Categories',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined, size: 22),
              selectedIcon: Icon(Icons.settings, size: 22),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
