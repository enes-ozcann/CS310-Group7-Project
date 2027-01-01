import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/ss_budget_service.dart';
import '../ss_expense_model.dart';
import '../ss_trip_model.dart';

/// Provider (ChangeNotifier) that manages shared budget state, offline cache
/// synchronization, form drafts, and duplicate-submit protection (Step 5).
class BudgetProvider extends ChangeNotifier {
  BudgetProvider({BudgetService? service})
      : _service = service ?? BudgetService() {
    _activeUserId = _service.currentUserId;
    _authSubscription = _service.authStateChanges.listen(_handleAuthChange);
  }

  final BudgetService _service;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<ExpenseSyncSnapshot>? _subscription;

  String? _activeUserId;
  String? _activeTripId;
  Trip? _currentTrip;
  List<Expense> _cachedExpenses = [];

  bool _isLoading = false;
  bool _hasData = false;
  bool _isSaving = false;
  bool _isOffline = false;
  bool _lastWriteQueuedOffline = false;
  DateTime? _lastSyncedAt;
  String? _errorMessage;
  ExpenseCategory? _filterCategory;

  bool get isLoading => _isLoading;
  bool get hasData => _hasData;
  bool get isSaving => _isSaving;
  bool get isOffline => _isOffline;
  bool get lastWriteQueuedOffline => _lastWriteQueuedOffline;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get errorMessage => _errorMessage;
  ExpenseCategory? get filterCategory => _filterCategory;

  void _handleAuthChange(User? user) {
    final nextUid = user?.uid;
    if (_activeUserId == nextUid) return;
    final previousUid = _activeUserId;

    _subscription?.cancel();
    _subscription = null;
    _activeUserId = nextUid;
    _activeTripId = null;
    _currentTrip = null;
    _cachedExpenses = [];
    _hasData = false;
    _isLoading = false;
    _isSaving = false;
    _isOffline = false;
    _lastWriteQueuedOffline = false;
    _lastSyncedAt = null;
    _errorMessage = null;
    _filterCategory = null;
    notifyListeners();

    // Clear previous user's local cache on logout so no other user can see it.
    if (nextUid == null && previousUid != null) {
      _service.clearCachedDataForUser(previousUid);
    }
  }

  /// Explicit offline toggle used when network drops or during offline widget tests.
  void setOfflineMode(bool offline, {DateTime? syncedAt}) {
    _isOffline = offline;
    if (syncedAt != null) _lastSyncedAt = syncedAt;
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

  // ---------------------------------------------------------------------------
  // Step 5.1: Unfinished Expense Form Draft Helpers
  // ---------------------------------------------------------------------------

  Future<ExpenseFormDraft?> loadExpenseDraft(String tripId) =>
      _service.loadExpenseDraft(tripId);

  Future<void> saveExpenseDraft(String tripId, ExpenseFormDraft draft) =>
      _service.saveExpenseDraft(tripId, draft);

  Future<void> clearExpenseDraft(String tripId) =>
      _service.clearExpenseDraft(tripId);

  // ---------------------------------------------------------------------------
  // Step 5.2: Offline-Aware Loading & Caching
  // ---------------------------------------------------------------------------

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
    _errorMessage = null;
    notifyListeners();

    // Pre-hydrate from local disk JSON cache if available (works without internet).
    final diskCache = await _service.readCachedExpenses(trip.id);
    if (diskCache != null &&
        (trip.expenses.isEmpty || _service.isFirebaseReady)) {
      _cachedExpenses = List<Expense>.from(diskCache.expenses);
      trip.expenses = List<Expense>.from(diskCache.expenses);
      if (diskCache.totalBudget != null) {
        trip.totalBudget = diskCache.totalBudget!;
      }
      _lastSyncedAt = diskCache.savedAt;
      _hasData = true;
    }

    if (!_service.isFirebaseReady || uid == null) {
      if (!_hasData) {
        _cachedExpenses = List<Expense>.from(trip.expenses);
        await _service.saveCachedExpenses(
          trip.id,
          _cachedExpenses,
          totalBudget: trip.totalBudget,
        );
        _lastSyncedAt ??= DateTime.now();
      }
      _isLoading = false;
      _hasData = true;
      notifyListeners();
      return;
    }

    if (_hasData) {
      // Show cached items right away while live Firestore check runs.
      _isLoading = false;
      notifyListeners();
    }

    _subscription = _service.watchExpensesWithMetadata(trip.id).listen(
      (snapshot) {
        _cachedExpenses = snapshot.expenses;
        if (_currentTrip != null && _currentTrip!.id == trip.id) {
          _currentTrip!.expenses = List<Expense>.from(snapshot.expenses);
        }
        _isOffline = snapshot.isFromCache;
        if (!snapshot.isFromCache) {
          _lastSyncedAt = snapshot.savedAt;
          _service.saveCachedExpenses(trip.id, snapshot.expenses);
        } else {
          _lastSyncedAt ??= snapshot.savedAt;
        }
        _isLoading = false;
        _hasData = true;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        if (_hasData) {
          // Keep showing cached data offline instead of blocking the screen.
          _isOffline = true;
          _errorMessage = null;
        } else {
          _errorMessage = 'Could not load expenses: $error';
        }
        notifyListeners();
      },
    );
  }

  Future<bool> addExpense(Trip trip, Expense expense) => _runWrite(() async {
        final newTotal = trip.totalSpent + expense.amount;
        final results = await Future.wait([
          _service.addExpense(trip.id, expense),
          _service.saveTotalSpent(trip.id, newTotal),
        ]);
        final writeResult = results.first as BudgetWriteResult<Expense>;
        final saved = writeResult.value;
        _lastWriteQueuedOffline = writeResult.queuedOffline;
        if (writeResult.queuedOffline) _isOffline = true;

        if (!trip.expenses.any((e) => e.id == saved.id)) {
          trip.expenses = [saved, ...trip.expenses];
        }
        _cachedExpenses = List<Expense>.from(trip.expenses);
        await _service.saveCachedExpenses(trip.id, _cachedExpenses);
        await _service.clearExpenseDraft(trip.id);
      });

  Future<bool> updateExpense(Trip trip, Expense updated) => _runWrite(() async {
        final updatedList = [
          for (final e in trip.expenses) e.id == updated.id ? updated : e,
        ];
        final newTotal = updatedList.fold(0.0, (s, e) => s + e.amount);
        final results = await Future.wait([
          _service.updateExpense(trip.id, updated),
          _service.saveTotalSpent(trip.id, newTotal),
        ]);
        final writeResult = results.first as BudgetWriteResult<void>;
        _lastWriteQueuedOffline = writeResult.queuedOffline;
        if (writeResult.queuedOffline) _isOffline = true;

        trip.expenses = updatedList;
        _cachedExpenses = List<Expense>.from(updatedList);
        await _service.saveCachedExpenses(trip.id, _cachedExpenses);
      });

  Future<bool> deleteExpense(Trip trip, String expenseId) => _runWrite(() async {
        final updatedList =
            trip.expenses.where((e) => e.id != expenseId).toList();
        final newTotal = updatedList.fold(0.0, (s, e) => s + e.amount);
        final results = await Future.wait([
          _service.deleteExpense(trip.id, expenseId),
          _service.saveTotalSpent(trip.id, newTotal),
        ]);
        final writeResult = results.first as BudgetWriteResult<void>;
        _lastWriteQueuedOffline = writeResult.queuedOffline;
        if (writeResult.queuedOffline) _isOffline = true;

        trip.expenses = updatedList;
        _cachedExpenses = List<Expense>.from(updatedList);
        await _service.saveCachedExpenses(trip.id, _cachedExpenses);
      });

  Future<bool> updateTotalBudget(Trip trip, double newBudget) =>
      _runWrite(() async {
        final writeResult = await _service.updateTripBudget(trip.id, newBudget);
        _lastWriteQueuedOffline = writeResult.queuedOffline;
        if (writeResult.queuedOffline) _isOffline = true;
        trip.totalBudget = newBudget;
        await _service.saveCachedExpenses(
          trip.id,
          _cachedExpenses,
          totalBudget: newBudget,
        );
      });

  /// Prevents duplicate concurrent writes from repeated quick taps (Step 5.4).
  Future<bool> _runWrite(Future<void> Function() action) async {
    if (_isSaving) return false;
    _isSaving = true;
    _lastWriteQueuedOffline = false;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      if (!_isOffline) _lastSyncedAt = DateTime.now();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSaving = false;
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
