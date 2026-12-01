// ignore_for_file: avoid_types_as_parameter_names

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../data/pet.dart';
import '../services/expense_service.dart';
import '../widgets/expense_chart.dart';
import '../widgets/expense_history.dart';
import '../widgets/add_expense_dialog.dart';
import '../widgets/budget_dialog.dart';

class ExpenseTracker extends StatefulWidget {
  final Pet pet;

  const ExpenseTracker({
    super.key,
    required this.pet,
  });

  @override
  State<ExpenseTracker> createState() => _ExpenseTrackerState();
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

  // Month navigation
  void _changeMonth(int offset) {
    setState(() {
      _month = DateTime(
        _month.year,
        _month.month + offset,
      );
    });
  }

  // Add an expense
  Future<void> _addExpense() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AddExpenseDialog(
        service: _service,
        petId: widget.pet.id,
        month: _month,
      ),
    );
  }

  // Edit monthly budgets
  Future<void> _editBudgets(
    Map<String, double> budgets,
  ) async {
    final values = await showDialog<Map<String, double>>(
      context: context,
      builder: (context) => BudgetDialog(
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
        SnackBar(
          content: Text('Unable to save budgets: $e'),
        ),
      );
    }
  }

  // Delete an expense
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
        SnackBar(
          content: Text('Unable to delete expense: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.getExpenses(widget.pet.id),
      builder: (context, expenseSnapshot) {
        if (expenseSnapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load expenses:\n${expenseSnapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        if (!expenseSnapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        // Filter expenses for selected month
        final monthExpenses = expenseSnapshot.data!.docs.where(
          (doc) {
            final date = doc.data()['date'];

            if (date is! Timestamp) return false;

            final d = date.toDate();

            return d.year == _month.year &&
                d.month == _month.month;
          },
        ).toList();

        // Calculate spending totals by category
        final spent = {
          for (final category in expenseCategories)
            category: 0.0,
        };

        for (final doc in monthExpenses) {
          final data = doc.data();

          final category = data['category'];
          final amount =
              (data['amount'] as num?)?.toDouble();

          if (category is String &&
              spent.containsKey(category) &&
              amount != null &&
              amount.isFinite &&
              amount >= 0) {
            spent[category] = spent[category]! + amount;
          }
        }

        // Listen to budgets for selected month
        return StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: _service.getBudgets(
            widget.pet.id,
            _month,
          ),
          builder: (context, budgetSnapshot) {
            if (budgetSnapshot.hasError) {
              return Center(
                child: Text(
                  'Failed to load budgets:\n${budgetSnapshot.error}',
                  textAlign: TextAlign.center,
                ),
              );
            }

            if (!budgetSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final data = budgetSnapshot.data!.data() ?? {};

            // Calculate budget by category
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
    final totalSpent = spent.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );

    final totalBudget = budgets.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );

    final remainingBudget = totalBudget - totalSpent;

    // Sort history by most recent date
    final sortedExpenses = [...expenses]
      ..sort((a, b) {
        final da =
            (a.data()['date'] as Timestamp).toDate();
        final db =
            (b.data()['date'] as Timestamp).toDate();

        return db.compareTo(da);
      });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Month selector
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

        // Summary cards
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
          _money.format(remainingBudget),
        ),

        const SizedBox(height: 24),

        // Pie chart and grouped bar chart
        ExpenseCharts(
          spent: spent,
          budgets: budgets,
        ),

        const SizedBox(height: 16),

        // Budget button
        OutlinedButton.icon(
          onPressed: () => _editBudgets(budgets),
          icon: const Icon(Icons.edit),
          label: const Text('Set Monthly Budgets'),
        ),

        const SizedBox(height: 12),

        // Add expense button
        FilledButton.icon(
          onPressed: _addExpense,
          icon: const Icon(Icons.add),
          label: const Text('Add Expense'),
        ),

        const SizedBox(height: 24),

        // Expense history
        ExpenseHistory(
          expenses: sortedExpenses,
          onDelete: _deleteExpense,
        ),
      ],
    );
  }

  // Summary card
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