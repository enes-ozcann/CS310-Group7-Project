import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../bc_baler/services/bc_trip_service.dart';
import '../ss_expense_model.dart';

/// Data-access layer for Budget & Expenses (Step 3).
/// Expenses live in users/{uid}/trips/{tripId}/expenses, under the trip
/// documents created by Baler's [BcTripService]. No widget calls Firebase.
class BudgetService {
  static const String _filterKey = 'ss_budget_selected_category';

  // Created lazily so unit tests without Firebase never touch it.
  late final BcTripService _tripService = BcTripService();

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  String? get currentUserId =>
      isFirebaseReady ? FirebaseAuth.instance.currentUser?.uid : null;

  Stream<User?> get authStateChanges => isFirebaseReady
      ? FirebaseAuth.instance.authStateChanges()
      : const Stream.empty();

  DocumentReference<Map<String, dynamic>> _tripDocument(String tripId) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(currentUserId)
        .collection('trips')
        .doc(tripId);
  }

  CollectionReference<Map<String, dynamic>> _expenses(String tripId) =>
      _tripDocument(tripId).collection('expenses');

  /// Read: live stream of the trip's expenses (newest first).
  Stream<List<Expense>> watchExpenses(String tripId) {
    return _expenses(tripId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => Expense.fromMap(doc.data(), id: doc.id))
            .toList());
  }

  /// Create: adds an expense document and returns it with its Firestore id.
  Future<Expense> addExpense(String tripId, Expense expense) async {
    if (currentUserId == null) return expense;
    final doc = _expenses(tripId).doc();
    final saved = expense.copyWith(id: doc.id, createdBy: currentUserId);
    await doc.set(saved.toMap()..['createdAt'] = FieldValue.serverTimestamp());
    return saved;
  }

  /// Update: overwrites the changed fields of an existing expense.
  Future<void> updateExpense(String tripId, Expense expense) async {
    if (currentUserId == null) return;
    await _expenses(tripId)
        .doc(expense.id)
        .set(expense.toMap(), SetOptions(merge: true));
  }

  /// Delete: removes an expense document.
  Future<void> deleteExpense(String tripId, String expenseId) async {
    if (currentUserId == null) return;
    await _expenses(tripId).doc(expenseId).delete();
  }

  /// Update: reuses Baler's trip service to change the trip's totalBudget.
  Future<void> updateTripBudget(String tripId, double totalBudget) async {
    if (currentUserId == null) return;
    await _tripService.updateTrip(tripId: tripId, totalBudget: totalBudget);
  }

  /// Stores the spent total on the trip document so My Trips can show it.
  Future<void> saveTotalSpent(String tripId, double totalSpent) async {
    if (currentUserId == null) return;
    try {
      await _tripDocument(tripId).update({'totalSpent': totalSpent});
    } catch (_) {
      // The trip may have been deleted; nothing to update.
    }
  }

  /// SharedPreferences: saves the selected category filter.
  Future<void> saveFilterPreference(ExpenseCategory? category) async {
    final prefs = await SharedPreferences.getInstance();
    if (category == null) {
      await prefs.remove(_filterKey);
    } else {
      await prefs.setString(_filterKey, category.name);
    }
  }

  /// SharedPreferences: restores the selected category filter.
  Future<ExpenseCategory?> loadFilterPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_filterKey);
    for (final category in ExpenseCategory.values) {
      if (category.name == saved) return category;
    }
    return null;
  }
}
