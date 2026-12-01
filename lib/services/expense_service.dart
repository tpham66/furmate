
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ExpenseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('User is not signed in');
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _expenses =>
      _db.collection('users').doc(_uid).collection('expenses');

  CollectionReference<Map<String, dynamic>> get _budgets =>
      _db.collection('users').doc(_uid).collection('expense_budgets');

  String _monthId(String petId, DateTime month) {
    final m = month.month.toString().padLeft(2, '0');
    return '${petId}_${month.year}-$m';
  }

  // CREATE
  Future<void> addExpense({
    required String petId,
    required String title,
    required String category,
    required double amount,
    DateTime? date,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Amount must be greater than zero');
    }

    await _expenses.add({
      'petId': petId,
      'title': title.trim(),
      'category': category,
      'amount': amount,
      'date': Timestamp.fromDate(date ?? DateTime.now()),
    });
  }

  // READ: expenses for a specific pet
  Stream<QuerySnapshot<Map<String, dynamic>>> getExpenses(
    String petId,
  ) {
    return _expenses
        .where('petId', isEqualTo: petId)
        .snapshots();
  }

  // UPDATE
  Future<void> updateExpense({
    required String expenseId,
    required String title,
    required String category,
    required double amount,
    required DateTime date,
  }) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Amount must be greater than zero');
    }

    await _expenses.doc(expenseId).update({
      'title': title.trim(),
      'category': category,
      'amount': amount,
      'date': Timestamp.fromDate(date),
    });
  }

  // DELETE
  Future<void> deleteExpense(String expenseId) async {
    await _expenses.doc(expenseId).delete();
  }

  // READ: monthly category budgets
  Stream<DocumentSnapshot<Map<String, dynamic>>> getBudgets(
    String petId,
    DateTime month,
  ) {
    return _budgets.doc(_monthId(petId, month)).snapshots();
  }

  // UPDATE: budget for one category
  Future<void> setBudget({
    required String petId,
    required DateTime month,
    required String category,
    required double amount,
  }) async {
    if (!amount.isFinite || amount < 0) {
      throw ArgumentError('Budget cannot be negative');
    }

    const allowedCategories = {
      'Food', 'Toys', 'Vet', 'Grooming', 'Other'
    };

    if (!allowedCategories.contains(category)) {
      throw ArgumentError('Invalid category');
    }

    await _budgets.doc(_monthId(petId, month)).set(
      {category: amount},
      SetOptions(merge: true),
    );
  }
}
