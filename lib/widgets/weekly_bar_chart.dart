import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';

class WeeklyIncomeExpenseBarChart extends StatelessWidget {
  final DateTime anchor;
  WeeklyIncomeExpenseBarChart({super.key, DateTime? anchor})
    : anchor = anchor ?? DateTime.now();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();

    // Monday-start week
    final monday = anchor.subtract(Duration(days: (anchor.weekday - 1)));
    final days = List.generate(7, (i) => monday.add(Duration(days: i)));

    final incomes = days.map(provider.incomeForDate).toList(growable: false);
    final expenses = days.map(provider.expenseForDate).toList(growable: false);
    final maxVal = [
      ...incomes,
      ...expenses,
    ].fold<double>(0, (m, v) => v > m ? v : m);
    final maxY = _niceMaxY(maxVal);

    if (maxY == 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No data for this week'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1.6,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY / 4,
              ),
              borderData: FlBorderData(show: false),
              barGroups: [
                for (int i = 0; i < 7; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 6,
                    barRods: [
                      BarChartRodData(
                        toY: incomes[i],
                        color: Colors.green,
                        width: 10,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      BarChartRodData(
                        toY: expenses[i],
                        color: Colors.red,
                        width: 10,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ],
                  ),
              ],
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    interval: maxY / 4,
                    getTitlesWidget: (value, meta) => Text(
                      '₹${value.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _dayLabel(value.toInt()),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final d = days[group.x];
                    final isIncome = rodIndex == 0;
                    final label = isIncome ? 'Income' : 'Expense';
                    return BarTooltipItem(
                      '${_dayLongLabel(d.weekday)}\n$label: ₹${rod.toY.toStringAsFixed(2)}',
                      const TextStyle(color: Colors.white),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: const [
            _Legend(color: Colors.green, label: 'Income'),
            _Legend(color: Colors.red, label: 'Expenses'),
          ],
        ),
      ],
    );
  }

  static String _dayLabel(int i) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    if (i < 0 || i >= labels.length) return '';
    return labels[i];
  }

  static String _dayLongLabel(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Monday';
      case DateTime.tuesday:
        return 'Tuesday';
      case DateTime.wednesday:
        return 'Wednesday';
      case DateTime.thursday:
        return 'Thursday';
      case DateTime.friday:
        return 'Friday';
      case DateTime.saturday:
        return 'Saturday';
      case DateTime.sunday:
        return 'Sunday';
      default:
        return '';
    }
  }

  static double _niceMaxY(double maxVal) {
    if (maxVal <= 0) return 0;
    // Add ~20% headroom and round to a neat step (1/2/5 * 10^n)
    final padded = maxVal * 1.2;
    final mag = math.pow(10, (math.log(padded) / math.ln10).floor()).toDouble();
    final scaled = (padded / mag);
    double nice;
    if (scaled <= 1) {
      nice = 1;
    } else if (scaled <= 2) {
      nice = 2;
    } else if (scaled <= 5) {
      nice = 5;
    } else {
      nice = 10;
    }
    return nice * mag;
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
