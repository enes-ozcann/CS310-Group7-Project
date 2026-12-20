import 'package:flutter/foundation.dart';

import '../../eo_enes/eo_place_model.dart';
import '../../ss_seyma/ss_trip_model.dart';
import 'ab_activity.dart';
import 'ab_packing_item.dart';
import 'ab_trip_content.dart';
import 'ab_trip_content_service.dart';

/// Scoped to a single TripDetailHubScreen, not shared between different trips.
class AbTripContentProvider extends ChangeNotifier {
  AbTripContentProvider({required this.trip, required this.durationDays}) {
    retry();
  }

  final Trip trip;
  final int durationDays;
  final AbTripContentService _service = AbTripContentService();
  bool _disposed = false;
  bool isLoading = true;
  bool saving = false;
  String? loadError;
  String? saveError;
  List<AbActivity> activities = [];

  List<AbPackingItem> _items = [];
  List<AbPackingItem> get items => _items;
  List<Place> get places => trip.savedPlaces;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  void _setContent(AbTripContent content) {
    _items = content.packing;
    trip.packingList.clear();
    trip.packingList.addAll(content.packing);
    trip.savedPlaces.clear();
    trip.savedPlaces.addAll(content.places);
    activities = content.activities;
  }

  Future<void> retry() async {
    isLoading = true;
    loadError = null;
    _changed();
    try {
      final content = await _service.load(trip.id);
      if (!_disposed) _setContent(content);
    } catch (error) {
      loadError = 'Could not load trip details: $error';
    } finally {
      isLoading = false;
      _changed();
    }
  }

  Future<bool> _save(String field, void Function(AbTripContent) edit) async {
    if (saving || isLoading || loadError != null || _disposed) return false;
    saving = true;
    saveError = null;
    _changed();
    try {
      final content = await _service.load(trip.id);
      if (_disposed) return false;
      edit(content);
      await _service.save(trip.id, field, content);
      if (!_disposed) _setContent(content);
      return true;
    } catch (error) {
      saveError = 'Could not save your changes. Please try again.';
      return false;
    } finally {
      saving = false;
      _changed();
    }
  }

  Future<bool> addItem(AbPackingItem item) {
    return _save('packingList', (content) {
      content.packing.add(item.copyWith(id: _service.newId(trip.id)));
    });
  }

  Future<bool> addSuggestions(List<AbPackingItem> suggestions) {
    return _save('packingList', (content) {
      final names = content.packing.map((item) => item.name.toLowerCase().trim()).toSet();
      for (final item in suggestions) {
        final name = item.name.toLowerCase().trim();
        if (!names.contains(name)) {
          content.packing.add(item.copyWith(id: _service.newId(trip.id)));
          names.add(name);
        }
      }
    });
  }

  Future<bool> changeItem(String id, {bool? packed, int quantityDelta = 0}) =>
      _save('packingList', (content) {
        final index = content.packing.indexWhere((item) => item.id == id);
        if (index < 0) return;
        final current = content.packing[index];
        content.packing[index] = current.copyWith(
          packed: packed,
          quantity: (current.quantity + quantityDelta).clamp(1, 999).toInt(),
        );
      });

  Future<bool> removeItem(String id) =>
      _save('packingList', (content) => content.packing.removeWhere((item) => item.id == id));

  Future<bool> addPlace(Place place) => _save('savedPlaces', (content) {
        if (!content.places.any((item) => item.id == place.id)) content.places.add(place);
      });

  Future<bool> removePlace(String id) =>
      _save('savedPlaces', (content) => content.places.removeWhere((place) => place.id == id));

  Future<bool> markPlace(String id, bool visited) => _save('savedPlaces', (content) {
        final index = content.places.indexWhere((place) => place.id == id);
        if (index >= 0) content.places[index] = content.places[index].copyWith(visited: visited);
      });

  Future<bool> addActivity(AbActivity activity) {
    return _save('activities', (content) {
      content.activities.add(activity.copyWith(id: _service.newId(trip.id)));
    });
  }

  Future<bool> markActivity(String id, bool done) => _save('activities', (content) {
        final index = content.activities.indexWhere((activity) => activity.id == id);
        if (index >= 0) content.activities[index] = content.activities[index].copyWith(done: done);
      });

  Future<bool> removeActivity(String id) =>
      _save('activities', (content) => content.activities.removeWhere((activity) => activity.id == id));

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
