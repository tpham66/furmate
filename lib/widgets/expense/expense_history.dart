import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'expense_chart.dart';

class ExpenseHistory extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> expenses;
  final Future<void> Function(String id) onDelete;

  const ExpenseHistory({
    super.key,
    required this.expenses,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(
      locale: 'en_US',
      symbol: '\$',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Expense History',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),

        if (expenses.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: Text('No expenses recorded'),
            ),
          ),

        for (final doc in expenses)
          Builder(
            builder: (context) {
              final data = doc.data();
              final category =
                  data['category']?.toString() ?? 'Other';

              final colorIndex =
                  expenseCategories.indexOf(category);

              final color = expenseColors[
                colorIndex == -1 ? 4 : colorIndex
              ];

              final amount =
                  (data['amount'] as num?)?.toDouble() ?? 0;

              final date =
                  (data['date'] as Timestamp?)?.toDate();

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color,
                    child: const Icon(
                      Icons.receipt,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(
                    data['title']?.toString() ?? 'Expense',
                  ),
                  subtitle: Text(
                    '$category • '
                    '${date == null ? 'Unknown date' : DateFormat('MMM d, yyyy').format(date)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(money.format(amount)),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => onDelete(doc.id),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
