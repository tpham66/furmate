import 'package:material_ui/material_ui.dart';
import 'expense_chart.dart';

class BudgetDialog extends StatefulWidget {
  final Map<String, double> budgets;

  const BudgetDialog({super.key, 
    required this.budgets,
  });

  @override
  State<BudgetDialog> createState() => BudgetDialogState();
}

class BudgetDialogState extends State<BudgetDialog> {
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