import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class BudgetPieChart extends StatelessWidget {
  final Map<String, double> data;
  const BudgetPieChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final total = data.values.fold<double>(0, (s, v) => s + v);
    final entries = data.entries.where((e) => e.value > 0).toList();
    return AspectRatio(
      aspectRatio: 1.3,
      child: PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: 48,
          sections: [
            for (int i = 0; i < entries.length; i++)
              PieChartSectionData(
                color: Colors.primaries[i % Colors.primaries.length],
                value: entries[i].value,
                title:
                    total == 0 ||
                        (entries[i].value / total) <
                            0.06 // hide labels for <6%
                    ? ''
                    : '${(entries[i].value / total * 100).toStringAsFixed(0)}%\n${entries[i].key}',
                radius: 64,
                titleStyle: const TextStyle(fontSize: 11, color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }
}
