import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartpackapp/bc_baler/bc_my_trips_page.dart';
import 'package:smartpackapp/bc_baler/services/bc_trip_provider.dart';
import 'package:smartpackapp/bc_baler/services/bc_trip_service.dart';

class _EmptyBcTripProvider extends ChangeNotifier implements BcTripProvider {
  @override
  List<BalerTripRecord> get trips => const [];

  @override
  List<BalerTripRecord> get activeTrips => const [];

  @override
  List<BalerTripRecord> get archivedTrips => const [];

  @override
  bool get isLoading => false;

  @override
  bool get isOffline => false;

  @override
  String? get errorMessage => null;

  @override
  void refresh() {}

  @override
  Future<String> addTrip({
    required String title,
    required String destination,
    required String country,
    required DateTime startDate,
    required DateTime endDate,
    required double totalBudget,
    required String currency,
    String imageUrl = '',
  }) async => 'test-trip';

  @override
  Future<void> archiveTrip(String tripId) async {}

  @override
  Future<void> unarchiveTrip(String tripId) async {}

  @override
  Future<void> deleteTrip(String tripId) async {}
}

void main() {
  testWidgets('shows the empty state when there are no active trips',
      (tester) async {
    final provider = _EmptyBcTripProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<BcTripProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: MyTripsPage(onCreateTrip: () {}),
          ),
        ),
      ),
    );

    expect(find.text('No trips yet'), findsOneWidget);
    expect(
      find.text('Create your first trip and it will appear here.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
