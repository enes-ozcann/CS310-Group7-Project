// Adapts Baler's saved trip to the team's existing shared Trip model.
// No changes to Baler's service or Seyma's model are required.
import '../../bc_baler/services/bc_trip_service.dart';
import '../../ss_seyma/ss_trip_model.dart';

class AbTripAdapter {
  static String dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static int days(BalerTripRecord record) {
    final start = DateTime.utc(record.startDate.year, record.startDate.month, record.startDate.day);
    final end = DateTime.utc(record.endDate.year, record.endDate.month, record.endDate.day);
    return (end.difference(start).inDays + 1).clamp(1, 3650).toInt();
  }

  static Trip toTrip(BalerTripRecord record) => Trip(
    id: record.id,
    title: record.title,
    destination: record.destination,
    country: record.country,
    startDate: dateLabel(record.startDate),
    endDate: dateLabel(record.endDate),
    daysToGo: record.daysToGo,
    imageUrl: record.imageUrl,
    totalBudget: record.totalBudget,
    currency: record.currency,
    expenses: [],
    // Mutable lists are required by the Alara provider; these are actual data,
    // not preview entries injected by the original UI prototype.
    packingList: [],
    savedPlaces: [],
    itinerary: [],
    currentTemp: 0,
    weatherCondition: 'Weather unavailable',
    weatherTips: [],
    isArchived: record.isArchived,
  );
}
