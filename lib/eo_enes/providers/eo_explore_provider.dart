import 'package:flutter/material.dart';

import '../eo_place_model.dart';
import '../services/eo_explore_service.dart';

class ExploreProvider extends ChangeNotifier {
  final ExploreService _service = ExploreService();

  List<Place> places = [];
  bool isLoading = false;
  bool hasSearched = false;
  String? errorMessage;

  Future<void> searchPlaces(String query) async {
    if (query.trim().length < 2) {
      places = [];
      hasSearched = true;
      errorMessage = 'Enter at least 2 characters.';
      notifyListeners();
      return;
    }

    isLoading = true;
    hasSearched = true;
    errorMessage = null;
    notifyListeners();

    try {
      places = await _service.searchPlaces(query);
    } catch (_) {
      places = [];
      errorMessage = 'Destinations could not be loaded. Please try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
