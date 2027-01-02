import 'package:flutter_test/flutter_test.dart';
import 'package:smartpackapp/bc_baler/services/bc_trip_service.dart';

void main() {
  group('BalerTripRecord.fromMap', () {
    test('uses safe defaults when optional fields are missing', () {
      final trip = BalerTripRecord.fromMap('trip-1', <String, dynamic>{});

      expect(trip.id, 'trip-1');
      expect(trip.title, isEmpty);
      expect(trip.destination, isEmpty);
      expect(trip.country, isEmpty);
      expect(trip.totalBudget, 0);
      expect(trip.totalSpent, 0);
      expect(trip.currency, '€');
      expect(trip.imageUrl, isEmpty);
      expect(trip.isArchived, isFalse);
      expect(trip.content, isNotNull);
      expect(trip.content!.packing, isEmpty);
      expect(trip.content!.places, isEmpty);
      expect(trip.content!.activities, isEmpty);
    });

    test('reads totalSpent from the saved trip map', () {
      final trip = BalerTripRecord.fromMap(
        'trip-2',
        <String, dynamic>{
          'title': 'Rome',
          'totalSpent': 42.5,
          'totalBudget': 500.0,
          'currency': '€',
        },
      );

      expect(trip.totalSpent, 42.5);
      expect(trip.totalBudget, 500.0);
      expect(trip.currency, '€');
    });
  });
}
