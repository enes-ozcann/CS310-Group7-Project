import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../services/ss_budget_service.dart';
import '../ss_expense_model.dart';
import '../ss_trip_model.dart';

/// Provider (ChangeNotifier) that keeps budget state shared across screens.
/// All Firestore and SharedPreferences calls live in [BudgetService].
class BudgetProvider extends ChangeNotifier {
  BudgetProvider({BudgetService? service})
      : _service = service ?? BudgetService() {
    _authSubscription = _service.authStateChanges.listen(_handleAuthChange);
  }

  final BudgetService _service;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<List<Expense>>? _subscription;

  String? _activeUserId;
  String? _activeTripId;
  Trip? _currentTrip;
  List<Expense> _cachedExpenses = [];

  bool _isLoading = false;
  bool _hasData = false;
  String? _errorMessage;
  ExpenseCategory? _filterCategory;

  bool get isLoading => _isLoading;
  bool get hasData => _hasData;
  String? get errorMessage => _errorMessage;
  ExpenseCategory? get filterCategory => _filterCategory;

  void _handleAuthChange(User? user) {
    if (_activeUserId == user?.uid) return;
    _subscription?.cancel();
    _subscription = null;
    _activeUserId = user?.uid;
    _activeTripId = null;
    _currentTrip = null;
    _cachedExpenses = [];
    _hasData = false;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  List<Expense> filteredExpenses(Trip trip) {
    if (_filterCategory == null) return trip.expenses;
    return trip.expenses.where((e) => e.category == _filterCategory).toList();
  }

  Future<void> initializeForTrip(Trip trip) async {
    _filterCategory = await _service.loadFilterPreference();
    await loadExpenses(trip);
  }

  Future<void> setFilterCategory(ExpenseCategory? category) async {
    _filterCategory = category;
    notifyListeners();
    await _service.saveFilterPreference(category);
  }

  /// Listens to the signed-in user's expenses for [trip].
  Future<void> loadExpenses(Trip trip, {bool forceRefresh = false}) async {
    final uid = _service.currentUserId;
    if (_activeUserId != uid) {
      _handleAuthChange(null);
      _activeUserId = uid;
    }

    _currentTrip = trip;

    if (!forceRefresh &&
        _activeTripId == trip.id &&
        _hasData &&
        _errorMessage == null) {
      trip.expenses = List<Expense>.from(_cachedExpenses);
      notifyListeners();
      return;
    }

    await _subscription?.cancel();
    _activeTripId = trip.id;
    _isLoading = true;
    _hasData = false;
    _errorMessage = null;
    notifyListeners();

    if (uid == null) {
      _cachedExpenses = List<Expense>.from(trip.expenses);
      _isLoading = false;
      _hasData = true;
      notifyListeners();
      return;
    }

    _subscription = _service.watchExpenses(trip.id).listen(
      (items) {
        _cachedExpenses = items;
        if (_currentTrip != null && _currentTrip!.id == trip.id) {
          _currentTrip!.expenses = List<Expense>.from(items);
        }
        _isLoading = false;
        _hasData = true;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = 'Could not load expenses: $error';
        notifyListeners();
      },
    );
  }

  Future<bool> addExpense(Trip trip, Expense expense) => _run(() async {
        final newTotal = trip.totalSpent + expense.amount;
        final results = await Future.wait([
          _service.addExpense(trip.id, expense),
          _service.saveTotalSpent(trip.id, newTotal),
        ]);
        final saved = results.first as Expense;
        if (!trip.expenses.any((e) => e.id == saved.id)) {
          trip.expenses = [saved, ...trip.expenses];
        }
        _cachedExpenses = List<Expense>.from(trip.expenses);
      });

  Future<bool> updateExpense(Trip trip, Expense updated) => _run(() async {
        final updatedList = [
          for (final e in trip.expenses) e.id == updated.id ? updated : e,
        ];
        final newTotal = updatedList.fold(0.0, (s, e) => s + e.amount);
        await Future.wait([
          _service.updateExpense(trip.id, updated),
          _service.saveTotalSpent(trip.id, newTotal),
        ]);
        trip.expenses = updatedList;
        _cachedExpenses = List<Expense>.from(updatedList);
      });

  Future<bool> deleteExpense(Trip trip, String expenseId) => _run(() async {
        final updatedList =
            trip.expenses.where((e) => e.id != expenseId).toList();
        final newTotal = updatedList.fold(0.0, (s, e) => s + e.amount);
        await Future.wait([
          _service.deleteExpense(trip.id, expenseId),
          _service.saveTotalSpent(trip.id, newTotal),
        ]);
        trip.expenses = updatedList;
        _cachedExpenses = List<Expense>.from(updatedList);
      });

  Future<bool> updateTotalBudget(Trip trip, double newBudget) => _run(() async {
        await _service.updateTripBudget(trip.id, newBudget);
        trip.totalBudget = newBudget;
      });

  Future<bool> _run(Future<void> Function() action) async {
    _errorMessage = null;
    try {
      await action();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _subscription?.cancel();
    super.dispose();
  }
}
