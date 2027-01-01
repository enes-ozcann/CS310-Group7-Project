import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../bc_baler/services/bc_trip_service.dart';
import '../ss_expense_model.dart';

/// Unfinished expense form state saved locally via SharedPreferences (Step 5.1).
class ExpenseFormDraft {
  const ExpenseFormDraft({
    this.title = '',
    this.amount = '',
    this.category = ExpenseCategory.food,
    this.date = '',
    this.notes = '',
  });

  final String title;
  final String amount;
  final ExpenseCategory category;
  final String date;
  final String notes;

  bool get isEmpty =>
      title.trim().isEmpty && amount.trim().isEmpty && notes.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'title': title,
        'amount': amount,
        'category': category.name,
        'date': date,
        'notes': notes,
      };

  factory ExpenseFormDraft.fromJson(Map<String, dynamic> map) {
    var resolvedCategory = ExpenseCategory.food;
    final rawCategory = map['category']?.toString() ?? '';
    for (final cat in ExpenseCategory.values) {
      if (cat.name == rawCategory) {
        resolvedCategory = cat;
        break;
      }
    }
    return ExpenseFormDraft(
      title: map['title']?.toString() ?? '',
      amount: map['amount']?.toString() ?? '',
      category: resolvedCategory,
      date: map['date']?.toString() ?? '',
      notes: map['notes']?.toString() ?? '',
    );
  }
}

/// Snapshot of expenses paired with sync timestamp and cache metadata (Step 5.2).
class ExpenseSyncSnapshot {
  const ExpenseSyncSnapshot({
    required this.expenses,
    required this.savedAt,
    required this.isFromCache,
    this.totalBudget,
  });

  final List<Expense> expenses;
  final DateTime savedAt;
  final bool isFromCache;
  final double? totalBudget;
}

/// Result of a write operation that may complete online or queue while offline.
class BudgetWriteResult<T> {
  const BudgetWriteResult({required this.value, required this.queuedOffline});

  final T value;
  final bool queuedOffline;
}

/// Data-access, local persistence, and offline caching layer for Budget & Expenses.
/// Keeps all Firestore, SharedPreferences, and JSON cache code out of widgets.
class BudgetService {
  BudgetService({
    this.userIdResolver,
    this.writeTimeout = const Duration(seconds: 4),
  });

  static const String _legacyFilterKey = 'ss_budget_selected_category';

  final String? Function()? userIdResolver;
  final Duration writeTimeout;

  // Created lazily so unit tests without Firebase never instantiate it.
  late final BcTripService _tripService = BcTripService();

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  String? get currentUserId {
    if (userIdResolver != null) return userIdResolver!();
    return isFirebaseReady ? FirebaseAuth.instance.currentUser?.uid : null;
  }

  String get _userScope => currentUserId ?? 'local_guest';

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

  /// Live stream with Firestore cache metadata so offline status is detected.
  Stream<ExpenseSyncSnapshot> watchExpensesWithMetadata(String tripId) {
    return _expenses(tripId)
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final items = snap.docs
          .map((doc) => Expense.fromMap(doc.data(), id: doc.id))
          .toList();
      return ExpenseSyncSnapshot(
        expenses: items,
        savedAt: DateTime.now(),
        isFromCache: snap.metadata.isFromCache,
      );
    });
  }

  /// Backward-compatible stream of expenses.
  Stream<List<Expense>> watchExpenses(String tripId) =>
      watchExpensesWithMetadata(tripId).map((s) => s.expenses);

  /// Create: adds an expense document; queues locally on timeout instead of hanging.
  Future<BudgetWriteResult<Expense>> addExpense(
    String tripId,
    Expense expense,
  ) async {
    if (!isFirebaseReady || currentUserId == null) {
      return BudgetWriteResult(value: expense, queuedOffline: false);
    }
    final doc = _expenses(tripId).doc();
    final saved = expense.copyWith(id: doc.id, createdBy: currentUserId);
    try {
      await doc
          .set(saved.toMap()..['createdAt'] = FieldValue.serverTimestamp())
          .timeout(writeTimeout);
      return BudgetWriteResult(value: saved, queuedOffline: false);
    } on TimeoutException {
      // Firestore keeps the write in its offline persistence queue to sync later.
      return BudgetWriteResult(value: saved, queuedOffline: true);
    }
  }

  /// Update: updates an existing expense with offline timeout protection.
  Future<BudgetWriteResult<void>> updateExpense(
    String tripId,
    Expense expense,
  ) async {
    if (!isFirebaseReady || currentUserId == null) {
      return const BudgetWriteResult(value: null, queuedOffline: false);
    }
    try {
      await _expenses(tripId)
          .doc(expense.id)
          .set(expense.toMap(), SetOptions(merge: true))
          .timeout(writeTimeout);
      return const BudgetWriteResult(value: null, queuedOffline: false);
    } on TimeoutException {
      return const BudgetWriteResult(value: null, queuedOffline: true);
    }
  }

  /// Delete: removes an expense document with offline timeout protection.
  Future<BudgetWriteResult<void>> deleteExpense(
    String tripId,
    String expenseId,
  ) async {
    if (!isFirebaseReady || currentUserId == null) {
      return const BudgetWriteResult(value: null, queuedOffline: false);
    }
    try {
      await _expenses(tripId).doc(expenseId).delete().timeout(writeTimeout);
      return const BudgetWriteResult(value: null, queuedOffline: false);
    } on TimeoutException {
      return const BudgetWriteResult(value: null, queuedOffline: true);
    }
  }

  /// Update: reuses Baler's trip service to update totalBudget with timeout.
  Future<BudgetWriteResult<void>> updateTripBudget(
    String tripId,
    double totalBudget,
  ) async {
    if (!isFirebaseReady || currentUserId == null) {
      return const BudgetWriteResult(value: null, queuedOffline: false);
    }
    try {
      await _tripService
          .updateTrip(tripId: tripId, totalBudget: totalBudget)
          .timeout(writeTimeout);
      return const BudgetWriteResult(value: null, queuedOffline: false);
    } on TimeoutException {
      return const BudgetWriteResult(value: null, queuedOffline: true);
    }
  }

  /// Stores totalSpent on the parent trip document without blocking forever offline.
  Future<void> saveTotalSpent(String tripId, double totalSpent) async {
    if (!isFirebaseReady || currentUserId == null) return;
    try {
      await _tripDocument(tripId)
          .update({'totalSpent': totalSpent})
          .timeout(writeTimeout);
    } catch (_) {
      // Trip may be deleted or device may be offline; queued or ignored safely.
    }
  }

  // ---------------------------------------------------------------------------
  // Step 5.1: SharedPreferences (Category Filter + Unfinished Expense Form Draft)
  // ---------------------------------------------------------------------------

  String get _scopedFilterKey => '${_legacyFilterKey}_$_userScope';

  Future<void> saveFilterPreference(ExpenseCategory? category) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (category == null) {
        await prefs.remove(_scopedFilterKey);
      } else {
        await prefs.setString(_scopedFilterKey, category.name);
      }
    } catch (_) {}
  }

  Future<ExpenseCategory?> loadFilterPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved =
          prefs.getString(_scopedFilterKey) ?? prefs.getString(_legacyFilterKey);
      if (saved == null || saved.isEmpty) return null;
      for (final category in ExpenseCategory.values) {
        if (category.name == saved) return category;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  String _draftKey(String tripId) =>
      'ss_expense_draft_${_userScope}_${_sanitize(tripId)}';

  /// Saves an unfinished expense form draft for the active user and trip.
  Future<void> saveExpenseDraft(String tripId, ExpenseFormDraft draft) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _draftKey(tripId);
      if (draft.isEmpty) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, jsonEncode(draft.toJson()));
      }
    } catch (_) {}
  }

  /// Restores an unfinished expense form draft; returns null on missing/corrupt data.
  Future<ExpenseFormDraft?> loadExpenseDraft(String tripId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey(tripId));
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final draft = ExpenseFormDraft.fromJson(decoded);
      return draft.isEmpty ? null : draft;
    } catch (_) {
      return null;
    }
  }

  /// Clears a saved expense form draft after confirmation or manual reset.
  Future<void> clearExpenseDraft(String tripId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey(tripId));
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Step 5.1 & 5.2: User-Scoped Local JSON Cache (Week 12 Caching Pattern)
  // Stores serialized JSON payloads via SharedPreferences so offline caching
  // works across Android APK, iOS, Desktop, Chrome Web, and widget tests.
  // ---------------------------------------------------------------------------

  String _cacheKey(String tripId, {String? forUserId}) {
    final userPart = _sanitize(forUserId ?? _userScope);
    final tripPart = _sanitize(tripId);
    return 'ss_budget_cache_${userPart}_$tripPart';
  }

  /// Saves expenses, optional totalBudget, and timestamp as a user-scoped JSON cache entry.
  Future<void> saveCachedExpenses(
    String tripId,
    List<Expense> expenses, {
    double? totalBudget,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing =
          totalBudget == null ? await readCachedExpenses(tripId) : null;
      final resolvedBudget = totalBudget ?? existing?.totalBudget;
      final payload = <String, dynamic>{
        'savedAt': DateTime.now().toUtc().toIso8601String(),
        'data': expenses.map((e) => e.toJson()).toList(),
      };
      if (resolvedBudget != null) {
        payload['totalBudget'] = resolvedBudget;
      }
      await prefs.setString(_cacheKey(tripId), jsonEncode(payload));
    } catch (_) {}
  }

  /// Reads cached expenses from local storage; safely returns null if missing or invalid.
  Future<ExpenseSyncSnapshot?> readCachedExpenses(String tripId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedJson = prefs.getString(_cacheKey(tripId));
      if (savedJson == null || savedJson.trim().isEmpty) return null;
      final decoded = jsonDecode(savedJson);
      if (decoded is! Map<String, dynamic>) return null;

      final savedAtRaw = decoded['savedAt'];
      final rawList = decoded['data'];
      if (rawList is! List) return null;

      final savedAt = savedAtRaw is String
          ? (DateTime.tryParse(savedAtRaw)?.toLocal() ?? DateTime.now())
          : DateTime.now();
      final cachedBudget = (decoded['totalBudget'] as num?)?.toDouble();
      final expenses = rawList
          .whereType<Map<String, dynamic>>()
          .map(Expense.fromJson)
          .toList();

      return ExpenseSyncSnapshot(
        expenses: expenses,
        savedAt: savedAt,
        isFromCache: true,
        totalBudget: cachedBudget,
      );
    } catch (_) {
      return null;
    }
  }

  /// Clears all user-specific cached budget data and form drafts for [userId] on logout.
  Future<void> clearCachedDataForUser(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sanitized = _sanitize(userId);
      final cachePrefix = 'ss_budget_cache_${sanitized}_';
      final draftPrefix = 'ss_expense_draft_${sanitized}_';
      final filterKey = '${_legacyFilterKey}_$userId';

      final keysToRemove = prefs.getKeys().where(
            (k) =>
                k.startsWith(cachePrefix) ||
                k.startsWith(draftPrefix) ||
                k == filterKey,
          );
      for (final key in keysToRemove.toList()) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  static String _sanitize(String input) =>
      input.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
}
