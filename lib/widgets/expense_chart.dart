import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

const expenseCategories = [
  'Food',
  'Toys',
  'Vet',
  'Grooming',
  'Other',
];

const expenseColors = [
  Color(0xFF50A58C),
  Color(0xFFE5AF62),
  Color(0xFF6687D9),
  Color(0xFFBD83BD),
  Color(0xFF93A0AC),
];

class ExpenseCharts extends StatelessWidget {
  final Map<String, double> spent;
  final Map<String, double> budgets;

  const ExpenseCharts({
    super.key,
    required this.spent,
    required this.budgets,
  });

  double get totalSpent =>
      spent.values.fold(0.0, (sum, value) => sum + value);

  double get maxValue {
    final values = [
      ...spent.values,
      ...budgets.values,
      1.0,
    ];

    return values.reduce((a, b) => a > b ? a : b) * 1.2;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Spending Breakdown',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        _buildPieChart(),
        const SizedBox(height: 12),
        _buildCategoryLegend(),
        const SizedBox(height: 24),
        Text(
          'Spent vs Budget',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        _buildBarChart(),
      ],
    );
  }

  Widget _buildPieChart() {
    if (totalSpent == 0) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: Text('No expenses this month'),
        ),
      );
    }

    return SizedBox(
      height: 240,
      child: PieChart(
        PieChartData(
          centerSpaceRadius: 45,
          sectionsSpace: 3,
          sections: [
            for (int i = 0; i < expenseCategories.length; i++)
              if ((spent[expenseCategories[i]] ?? 0) > 0)
                PieChartSectionData(
                  value: spent[expenseCategories[i]] ?? 0.0,
                  color: expenseColors[i],
                  radius: 65,
                  title:
                      '${(spent[expenseCategories[i]] ?? 0.0 / totalSpent * 100).toStringAsFixed(0)}%',
                  titleStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
          ],
        ),
      ),
    );
  }

  
  Widget _buildCategoryLegend() {
    final money = NumberFormat.currency(
      locale: 'en_US',
      symbol: '\$',
    );

    return Column(
      children: [
        for (int i = 0; i < expenseCategories.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 8,
              horizontal: 16,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 8,
                  backgroundColor: expenseColors[i],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(expenseCategories[i]),
                ),
                Text(
                  money.format(
                    spent[expenseCategories[i]] ?? 0.0,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBarChart() {
    return Column(
      children: [
        const Row(
          children: [
            Icon(Icons.square, color: Color(0xFF6687D9)),
            Text(' Spent    '),
            Icon(Icons.square, color: Color(0xFFBFC7D4)),
            Text(' Budget'),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 270,
          child: BarChart(
            BarChartData(
              maxY: maxValue,
              alignment: BarChartAlignment.spaceAround,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();

                      if (index < 0 ||
                          index >= expenseCategories.length ||
                          value != index.toDouble()) {
                        return const SizedBox.shrink();
                      }

                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          expenseCategories[index],
                          style: const TextStyle(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (int i = 0; i < expenseCategories.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: spent[expenseCategories[i]] ?? 0,
                        color: const Color(0xFF6687D9),
                        width: 12,
                      ),
                      BarChartRodData(
                        toY: budgets[expenseCategories[i]] ?? 0,
                        color: const Color(0xFFBFC7D4),
                        width: 12,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
