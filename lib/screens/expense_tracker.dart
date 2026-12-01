import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/pet.dart';
import '../services/expense_service.dart';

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

class ExpenseTracker extends StatefulWidget {
  final Pet pet;

  const ExpenseTracker({
    super.key,
    required this.pet,
  });

  @override
  State<ExpenseTracker> createState() => _ExpenseTrackerState();
}


class _AddExpenseDialog extends StatefulWidget {
  final ExpenseService service;
  final String petId;
  final DateTime month;

  const _AddExpenseDialog({
    required this.service,
    required this.petId,
    required this.month,
  });

  @override
  State<_AddExpenseDialog> createState() =>
      _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<_AddExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();

  String _category = 'Food';
  bool _saving = false;
  late DateTime _date;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    _date = now.year == widget.month.year &&
            now.month == widget.month.month
        ? now
        : DateTime(widget.month.year, widget.month.month, 1);
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setState(() => _date = date);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _saving = true);

    try {
      await widget.service.addExpense(
        petId: widget.petId,
        title: _titleController.text.trim(),
        category: _category,
        amount: double.parse(_amountController.text.trim()),
        date: _date,
      );

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add expense: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Expense'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Expense Name',
                  hintText: 'e.g. Royal Canin',
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter an expense name'
                        : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '\$',
                ),
                validator: (value) {
                  final amount = double.tryParse(
                    value?.trim() ?? '',
                  );

                  if (amount == null ||
                      !amount.isFinite ||
                      amount <= 0) {
                    return 'Enter a valid amount';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                ),
                items: expenseCategories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _category = value);
                  }
                },
              ),

              const SizedBox(height: 12),

              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text(
                  DateFormat('MMM d, yyyy').format(_date),
                ),
                trailing: const Icon(Icons.edit_calendar),
                onTap: _selectDate,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving
              ? null
              : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Text('Save'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }
}


class _BudgetDialog extends StatefulWidget {
  final Map<String, double> budgets;

  const _BudgetDialog({
    required this.budgets,
  });

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final _formKey = GlobalKey<FormState>();

  late final Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();

    _controllers = {
      for (final category in expenseCategories)
        category: TextEditingController(
          text: widget.budgets[category]!
              .toStringAsFixed(2),
        ),
    };
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final values = {
      for (final category in expenseCategories)
        category: double.parse(
          _controllers[category]!.text.trim(),
        ),
    };

    Navigator.pop(context, values);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Monthly Budgets'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final category in expenseCategories)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: _controllers[category],
                    keyboardType:
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: '$category Budget',
                      prefixText: '\$',
                    ),
                    validator: (value) {
                      final amount = double.tryParse(
                        value?.trim() ?? '',
                      );

                      if (amount == null ||
                          !amount.isFinite ||
                          amount < 0) {
                        return 'Enter a valid budget';
                      }

                      return null;
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save Budgets'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}

class _ExpenseTrackerState extends State<ExpenseTracker> {
  final ExpenseService _service = ExpenseService();

  DateTime _month = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  final _money = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
  );

  void _changeMonth(int offset) {
    setState(() {
      _month = DateTime(
        _month.year,
        _month.month + offset,
      );
    });
  }

  Future<void> _addExpense() async {
    await showDialog<void>(
      context: context,
      builder: (context) => _AddExpenseDialog(
        service: _service,
        petId: widget.pet.id,
        month: _month,
      ),
    );
  }

  Future<void> _editBudgets(
    Map<String, double> budgets,
  ) async {
    final values = await showDialog<Map<String, double>>(
      context: context,
      builder: (context) => _BudgetDialog(
        budgets: budgets,
      ),
    );

    if (values == null) return;

    try {
      for (final entry in values.entries) {
        await _service.setBudget(
          petId: widget.pet.id,
          month: _month,
          category: entry.key,
          amount: entry.value,
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save budgets: $e')),
      );
    }
  }

  Future<void> _deleteExpense(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete expense?'),
        content: const Text(
          'This expense will be removed from the history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deleteExpense(id);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete expense: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.getExpenses(widget.pet.id),
      builder: (context, expenseSnapshot) {
        if (expenseSnapshot.hasError) {
          return const Center(
            child: Text('Failed to load expenses'),
          );
        }

        if (!expenseSnapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final monthExpenses = expenseSnapshot.data!.docs.where(
          (doc) {
            final date = doc.data()['date'];

            if (date is! Timestamp) return false;

            final d = date.toDate();

            return d.year == _month.year &&
                d.month == _month.month;
          },
        ).toList();

        final spent = {
          for (final category in expenseCategories)
            category: 0.0,
        };

        for (final doc in monthExpenses) {
          final data = doc.data();

          final category = data['category'];
          final amount = (data['amount'] as num?)?.toDouble();

          if (category is String &&
              spent.containsKey(category) &&
              amount != null &&
              amount.isFinite &&
              amount >= 0) {
            spent[category] = spent[category]! + amount;
          }
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _service.getBudgets(widget.pet.id, _month),
          builder: (context, budgetSnapshot) {
            if (budgetSnapshot.hasError) {
              return const Center(
                child: Text('Failed to load budgets'),
              );
            }

            if (!budgetSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final data = budgetSnapshot.data!.data() ?? {};

            final budgets = {
              for (final category in expenseCategories)
                category:
                    (data[category] as num?)?.toDouble() ?? 0.0,
            };

            return _buildDashboard(
              spent,
              budgets,
              monthExpenses,
            );
          },
        );
      },
    );
  }

  Widget _buildDashboard(
    Map<String, double> spent,
    Map<String, double> budgets,
    List<QueryDocumentSnapshot<Map<String, dynamic>>>
        expenses,
  ) {
    final totalSpent =
        spent.values.fold<double>(0, (sum, value) => sum + value);

    final totalBudget =
        budgets.values.fold<double>(0, (sum, value) => sum + value);

    final maxValue = [
      ...spent.values,
      ...budgets.values,
      1.0,
    ].reduce((a, b) => a > b ? a : b) * 1.2;

    expenses.sort((a, b) {
      final da = (a.data()['date'] as Timestamp).toDate();
      final db = (b.data()['date'] as Timestamp).toDate();
      return db.compareTo(da);
    });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _changeMonth(-1),
            ),
            Text(
              DateFormat('MMMM yyyy').format(_month),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _changeMonth(1),
            ),
          ],
        ),

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Total Spent',
                _money.format(totalSpent),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _summaryCard(
                'Budget',
                _money.format(totalBudget),
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        _summaryCard(
          'Remaining Budget',
          _money.format(totalBudget - totalSpent),
        ),

        const SizedBox(height: 24),

        Text(
          'Spending Breakdown',
          style: Theme.of(context).textTheme.titleLarge,
        ),

        const SizedBox(height: 16),

        if (totalSpent == 0)
          const SizedBox(
            height: 180,
            child: Center(
              child: Text('No expenses this month'),
            ),
          )
        else
          SizedBox(
            height: 240,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 45,
                sectionsSpace: 3,
                sections: [
                  for (int i = 0;
                      i < expenseCategories.length;
                      i++)
                    if (spent[expenseCategories[i]]! > 0)
                      PieChartSectionData(
                        value: spent[expenseCategories[i]]!,
                        color: expenseColors[i],
                        radius: 65,
                        title:
                            '${(spent[expenseCategories[i]]! / totalSpent * 100).toStringAsFixed(0)}%',
                        titleStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 12),

        for (int i = 0; i < expenseCategories.length; i++)
          ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 8,
              backgroundColor: expenseColors[i],
            ),
            title: Text(expenseCategories[i]),
            trailing: Text(
              _money.format(spent[expenseCategories[i]]),
            ),
          ),

        const SizedBox(height: 24),

        Text(
          'Spent vs Budget',
          style: Theme.of(context).textTheme.titleLarge,
        ),

        const SizedBox(height: 12),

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
                for (int i = 0;
                    i < expenseCategories.length;
                    i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: spent[expenseCategories[i]]!,
                        color: const Color(0xFF6687D9),
                        width: 12,
                      ),
                      BarChartRodData(
                        toY: budgets[expenseCategories[i]]!,
                        color: const Color(0xFFBFC7D4),
                        width: 12,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        OutlinedButton.icon(
          onPressed: () => _editBudgets(budgets),
          icon: const Icon(Icons.edit),
          label: const Text('Set Monthly Budgets'),
        ),

        const SizedBox(height: 12),

        FilledButton.icon(
          onPressed: _addExpense,
          icon: const Icon(Icons.add),
          label: const Text('Add Expense'),
        ),

        const SizedBox(height: 24),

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
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: expenseColors[
                    expenseCategories.indexOf(
                      doc.data()['category'],
                    ) < 0
                        ? 4
                        : expenseCategories.indexOf(
                            doc.data()['category'],
                          )
                  ],
                child: const Icon(
                  Icons.receipt,
                  color: Colors.white,
                ),
              ),
              title: Text(doc.data()['title'] ?? 'Expense'),
              subtitle: Text(
                '${doc.data()['category']} • '
                '${DateFormat('MMM d, yyyy').format(
                  (doc.data()['date'] as Timestamp).toDate(),
                )}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _money.format(
                      (doc.data()['amount'] as num).toDouble(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deleteExpense(doc.id),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _summaryCard(String label, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}
