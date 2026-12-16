import 'dart:async';

import 'package:flutter/foundation.dart';

import 'bc_trip_service.dart';

class BcTripProvider extends ChangeNotifier {
  BcTripProvider({BcTripService? tripService})
      : _tripService = tripService ?? BcTripService() {
    _listenToTrips();
  }

  final BcTripService _tripService;
  StreamSubscription<List<BalerTripRecord>>? _tripSubscription;

  List<BalerTripRecord> _trips = [];
  bool _isLoading = true;
  String? _errorMessage;

  List<BalerTripRecord> get trips => List.unmodifiable(_trips);
  List<BalerTripRecord> get activeTrips =>
      _trips.where((trip) => !trip.isArchived).toList();
  List<BalerTripRecord> get archivedTrips =>
      _trips.where((trip) => trip.isArchived).toList();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Listen for changes so the trip pages stay in sync.
  void _listenToTrips() {
    _tripSubscription?.cancel();
    _isLoading = true;
    _errorMessage = null;

    _tripSubscription = _tripService.watchTrips().listen(
      (items) {
        _trips = items;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = error.toString();
        notifyListeners();
      },
    );
  }

  // Restart the listener if loading the trip list fails.
  void refresh() {
    _listenToTrips();
    notifyListeners();
  }

  Future<String> addTrip({
    required String title,
    required String destination,
    required String country,
    required DateTime startDate,
    required DateTime endDate,
    required double totalBudget,
    required String currency,
    String imageUrl = '',
  }) {
    return _tripService.createTrip(
      title: title,
      destination: destination,
      country: country,
      startDate: startDate,
      endDate: endDate,
      totalBudget: totalBudget,
      currency: currency,
      imageUrl: imageUrl,
    );
  }

  Future<void> archiveTrip(String tripId) {
    return _tripService.setArchived(tripId: tripId, archived: true);
  }

  Future<void> unarchiveTrip(String tripId) {
    return _tripService.setArchived(tripId: tripId, archived: false);
  }

  Future<void> deleteTrip(String tripId) {
    return _tripService.deleteTrip(tripId);
  }

  @override
  void dispose() {
    _tripSubscription?.cancel();
    super.dispose();
  }
}
