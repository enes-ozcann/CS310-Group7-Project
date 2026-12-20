import '../ab_alara/ab_packing_item_model.dart';
import '../eo_enes/eo_place_model.dart';
import 'ss_expense_model.dart';

class TripDayItinerary {
  final String dayNumber;
  final String month;
  final String title;
  final String description;

  const TripDayItinerary({
    required this.dayNumber,
    required this.month,
    required this.title,
    required this.description,
  });

  factory TripDayItinerary.fromMap(Map<String, dynamic> map) {
    return TripDayItinerary(
      dayNumber: map['dayNumber']?.toString() ?? '01',
      month: map['month']?.toString() ?? 'JAN',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'dayNumber': dayNumber,
        'month': month,
        'title': title,
        'description': description,
      };
}

/// Unified Trip Model connecting all member features:
/// - Baler (bc_): Trip listing, dates, destination, archive status
/// - Enes (eo_): Weather condition, saved places, overview
/// - Alara (ab_): Packing checklist items
/// - Seyma (ss_): Budget tracking, total budget, expense list & serialization
class Trip {
  final String id;
  final String title;
  final String destination;
  final String country;
  final String startDate;
  final String endDate;
  final int daysToGo;
  final String imageUrl;
  double totalBudget;
  final String currency;
  List<Expense> expenses;
  final List<PackingPreviewItem> packingList;
  final List<Place> savedPlaces;
  final List<TripDayItinerary> itinerary;
  final int currentTemp;
  final String weatherCondition;
  final List<String> weatherTips;
  bool isArchived;
  final String? createdBy;
  final DateTime? createdAt;

  Trip({
    required this.id,
    required this.title,
    required this.destination,
    required this.country,
    required this.startDate,
    required this.endDate,
    required this.daysToGo,
    required this.imageUrl,
    required this.totalBudget,
    this.currency = '€',
    required List<Expense> expenses,
    required this.packingList,
    required this.savedPlaces,
    required this.itinerary,
    required this.currentTemp,
    required this.weatherCondition,
    required this.weatherTips,
    this.isArchived = false,
    this.createdBy,
    this.createdAt,
  }) : expenses = List<Expense>.from(expenses);

  /// Safe deserialization from Firestore Map or JSON.
  factory Trip.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawExpenses = map['expenses'] as List<dynamic>? ?? [];
    final rawPlaces = map['savedPlaces'] as List<dynamic>? ?? [];
    final rawItinerary = map['itinerary'] as List<dynamic>? ?? [];
    final rawTips = map['weatherTips'] as List<dynamic>? ?? [];

    return Trip(
      id: (id != null && id.isNotEmpty) ? id : (map['id']?.toString() ?? ''),
      title: map['title']?.toString() ?? 'Untitled Trip',
      destination: map['destination']?.toString() ?? '',
      country: map['country']?.toString() ?? '',
      startDate: map['startDate']?.toString() ?? '',
      endDate: map['endDate']?.toString() ?? '',
      daysToGo: (map['daysToGo'] as num?)?.toInt() ?? 0,
      imageUrl: map['imageUrl']?.toString() ?? 'assets/images/rome.png',
      totalBudget: (map['totalBudget'] as num?)?.toDouble() ?? 0.0,
      currency: map['currency']?.toString() ?? '€',
      expenses: rawExpenses
          .whereType<Map<String, dynamic>>()
          .map(Expense.fromMap)
          .toList(),
      packingList: const [],
      savedPlaces: rawPlaces
          .whereType<Map<String, dynamic>>()
          .map(Place.fromJson)
          .toList(),
      itinerary: rawItinerary
          .whereType<Map<String, dynamic>>()
          .map(TripDayItinerary.fromMap)
          .toList(),
      currentTemp: (map['currentTemp'] as num?)?.toInt() ?? 20,
      weatherCondition: map['weatherCondition']?.toString() ?? 'Clear',
      weatherTips: rawTips.map((t) => t.toString()).toList(),
      isArchived: map['isArchived'] as bool? ?? false,
      createdBy: map['createdBy'] as String?,
      createdAt: _parseDateTime(map['createdAt']),
    );
  }

  factory Trip.fromJson(Map<String, dynamic> json) => Trip.fromMap(json);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'destination': destination,
      'country': country,
      'startDate': startDate,
      'endDate': endDate,
      'daysToGo': daysToGo,
      'imageUrl': imageUrl,
      'totalBudget': totalBudget,
      'currency': currency,
      'expenses': expenses.map((e) => e.toMap()).toList(),
      'savedPlaces': savedPlaces.map((p) => p.toJson()).toList(),
      'itinerary': itinerary.map((i) => i.toMap()).toList(),
      'currentTemp': currentTemp,
      'weatherCondition': weatherCondition,
      'weatherTips': weatherTips,
      'isArchived': isArchived,
      if (createdBy != null) 'createdBy': createdBy,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() => toMap();

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    try {
      return (value as dynamic).toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  double get totalSpent => expenses.fold(0.0, (sum, item) => sum + item.amount);
  double get remainingBudget => totalBudget - totalSpent;
  double get utilizationPercentage =>
      totalBudget > 0 ? (totalSpent / totalBudget).clamp(0.0, 1.0) : 0.0;
  int get packedCount => packingList.where((p) => p.packed).length;
}
