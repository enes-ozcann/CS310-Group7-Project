import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartpackapp/ab_alara/ab_theme.dart';
import 'package:smartpackapp/eo_enes/eo_place_model.dart';
import 'package:smartpackapp/ss_seyma/providers/ss_budget_provider.dart';
import 'package:smartpackapp/ss_seyma/ss_budget_tab.dart';
import 'package:smartpackapp/ss_seyma/ss_expense_model.dart';
import 'package:smartpackapp/ss_seyma/ss_trip_model.dart';
import 'package:smartpackapp/ss_seyma/ss_validator_utils.dart';

Trip _createSampleTrip() {
  return Trip(
    id: 'trip-rome-1',
    title: 'Rome Spring Trip',
    destination: 'Rome',
    country: 'Italy',
    startDate: 'May 10',
    endDate: 'May 15',
    daysToGo: 12,
    imageUrl: 'assets/images/rome.png',
    totalBudget: 1000,
    currency: '€',
    expenses: [
      const Expense(
        id: 'exp-1',
        title: 'Hotel Room',
        amount: 400,
        category: ExpenseCategory.accommodation,
        date: 'May 10, 2026',
        notes: 'City center',
      ),
      const Expense(
        id: 'exp-2',
        title: 'Pasta Dinner',
        amount: 45,
        category: ExpenseCategory.food,
        date: 'May 11, 2026',
      ),
    ],
    packingList: const [],
    savedPlaces: const [
      Place(
        id: 'colosseum',
        name: 'Colosseum',
        city: 'Rome',
        country: 'Italy',
        category: 'Historical',
        description: 'Ancient amphitheatre',
      ),
    ],
    itinerary: const [
      TripDayItinerary(
        dayNumber: '01',
        month: 'MAY',
        title: 'Arrival',
        description: 'Check-in and walk',
      ),
    ],
    currentTemp: 23,
    weatherCondition: 'Sunny',
    weatherTips: const ['Bring sunglasses'],
  );
}

void main() {
  group('Expense & Trip Model Serialization (Step 3.1)', () {
    test('Expense converts toMap/fromMap and toJson/fromJson accurately', () {
      final original = Expense(
        id: 'e-100',
        title: 'Train Ticket',
        amount: 32.5,
        category: ExpenseCategory.transport,
        date: 'Jun 02, 2026',
        notes: 'Express',
        createdBy: 'uid-28033',
        createdAt: DateTime.utc(2026, 6, 2, 10, 30),
      );

      final json = original.toJson();
      final parsed = Expense.fromJson(json);

      expect(parsed.id, 'e-100');
      expect(parsed.title, 'Train Ticket');
      expect(parsed.amount, 32.5);
      expect(parsed.category, ExpenseCategory.transport);
      expect(parsed.notes, 'Express');
      expect(parsed.createdBy, 'uid-28033');
      expect(parsed.createdAt, DateTime.utc(2026, 6, 2, 10, 30));
    });

    test('Expense.fromMap handles missing or null fields without crashing', () {
      final parsed = Expense.fromMap({
        'amount': 'invalid_number',
        'category': 'unknown_category',
      });

      expect(parsed.id, '');
      expect(parsed.title, 'Untitled Expense');
      expect(parsed.amount, 0.0);
      expect(parsed.category, ExpenseCategory.other);
      expect(parsed.notes, isNull);
    });

    test('Trip computes budget totals and serializes nested models', () {
      final trip = _createSampleTrip();
      expect(trip.totalSpent, 445.0);
      expect(trip.remainingBudget, 555.0);
      expect(trip.utilizationPercentage, closeTo(0.445, 0.001));

      final map = trip.toMap();
      final restored = Trip.fromMap(map);
      expect(restored.title, 'Rome Spring Trip');
      expect(restored.expenses.length, 2);
      expect(restored.savedPlaces.first.name, 'Colosseum');
      expect(restored.itinerary.first.title, 'Arrival');
    });
  });

  group('ValidatorUtils Tests', () {
    test('Validates email, amount, and password rules', () {
      expect(ValidatorUtils.validateEmail(''), isNotNull);
      expect(ValidatorUtils.validateEmail('seyma@sabanciuniv.edu'), isNull);

      expect(ValidatorUtils.validateAmount('-10'), isNotNull);
      expect(ValidatorUtils.validateAmount('abc'), isNotNull);
      expect(ValidatorUtils.validateAmount('125.50'), isNull);

      expect(ValidatorUtils.validatePassword('123'), isNotNull);
      expect(ValidatorUtils.validatePassword('secure123'), isNull);
    });
  });

  group('BudgetProvider & SharedPreferences State Management (Step 3.2 & 3.4)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('Persists category filter in SharedPreferences and performs CRUD', () async {
      final trip = _createSampleTrip();
      final provider = BudgetProvider();

      await provider.initializeForTrip(trip);
      expect(trip.expenses.length, 2);
      expect(trip.totalSpent, 445.0);

      // Persist filter selection
      await provider.setFilterCategory(ExpenseCategory.food);
      expect(provider.filteredExpenses(trip).length, 1);

      // New provider instance should restore saved filter from SharedPreferences
      final secondProvider = BudgetProvider();
      await secondProvider.initializeForTrip(trip);
      expect(secondProvider.filterCategory, ExpenseCategory.food);

      // Add expense
      await provider.addExpense(
        trip,
        const Expense(
          id: 'exp-3',
          title: 'Museum Entry',
          amount: 25,
          category: ExpenseCategory.activities,
          date: 'May 12, 2026',
        ),
      );
      expect(trip.totalSpent, 470.0);

      // Update total budget
      await provider.updateTotalBudget(trip, 1200);
      expect(trip.remainingBudget, 730.0);

      // Delete expense
      await provider.deleteExpense(trip, 'exp-1');
      expect(trip.totalSpent, 70.0);
    });
  });

  testWidgets('BudgetTab renders summary, validates form, and adds expense without overflow', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final trip = _createSampleTrip();

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => BudgetProvider(),
        child: MaterialApp(
          theme: appTheme,
          home: Scaffold(body: BudgetTab(trip: trip)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budget Overview'), findsOneWidget);
    expect(find.text('Hotel Room'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Open Add Expense Dialog
    await tester.tap(find.text('Add Expense'));
    await tester.pumpAndSettle();

    // Submit empty form -> expect inline validation errors
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter an expense title'), findsOneWidget);

    // Fill valid expense details
    await tester.enterText(find.byType(TextFormField).at(0), 'Gelato');
    await tester.enterText(find.byType(TextFormField).at(1), '10');
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    // Confirm AlertDialog
    expect(find.text('Save Expense?'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Gelato'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
