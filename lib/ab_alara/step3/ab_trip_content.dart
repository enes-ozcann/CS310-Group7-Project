import '../../eo_enes/eo_place_model.dart';
import 'ab_activity.dart';
import 'ab_packing_item.dart';

/// The fields owned by Alara, stored on Baler's existing trip document.
class AbTripContent {
  AbTripContent({
    List<AbPackingItem>? packing,
    List<Place>? places,
    List<AbActivity>? activities,
  })  : packing = List.of(packing ?? []),
        places = List.of(places ?? []),
        activities = List.of(activities ?? []);

  final List<AbPackingItem> packing;
  final List<Place> places;
  final List<AbActivity> activities;

  static List<Map<String, dynamic>> _maps(dynamic value) {
    final result = <Map<String, dynamic>>[];
    if (value is List) {
      for (final item in value) {
        if (item is Map) result.add(Map<String, dynamic>.from(item));
      }
    }
    return result;
  }

  // Enes's fromJson parses Open-Meteo results, not persisted place data.
  static Place storedPlace(Map<String, dynamic> map) => Place(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? '',
        city: (map['admin1'] ?? map['city'])?.toString() ?? '',
        category: map['category']?.toString() ?? 'Destination',
        description: map['description']?.toString() ?? '',
        image: map['image']?.toString() ?? '',
        isLocal: map['isLocal'] == true,
        visited: map['visited'] == true,
        country: map['country']?.toString() ?? '',
        latitude: (map['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (map['longitude'] as num?)?.toDouble() ?? 0,
        population: (map['population'] as num?)?.toInt() ?? 0,
      );

  factory AbTripContent.fromMap(Map<String, dynamic> map) => AbTripContent(
        packing: _maps(map['packingList']).map(AbPackingItem.fromMap).toList(),
        places: _maps(map['savedPlaces']).map(storedPlace).toList(),
        activities: _maps(map['activities']).map(AbActivity.fromMap).toList(),
      );

  Map<String, dynamic> toMap() => {
        'packingList': packing.map((item) => item.toMap()).toList(),
        'savedPlaces': places.map((place) => place.toJson()).toList(),
        'activities': activities.map((activity) => activity.toMap()).toList(),
      };
}
