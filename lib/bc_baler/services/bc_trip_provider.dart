import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'bc_trip_service.dart';

class BcTripProvider extends ChangeNotifier {
  BcTripProvider({BcTripService? tripService, FirebaseAuth? auth})
      : _tripService = tripService ?? BcTripService(),
        _auth = auth ?? FirebaseAuth.instance {
    _authSubscription = _auth.authStateChanges().listen(_handleAuthChange);
  }

  final BcTripService _tripService;
  final FirebaseAuth _auth;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<List<BalerTripRecord>>? _tripSubscription;
  List<BalerTripRecord> _trips = [];
  bool _isLoading = false;
  bool _isOffline = false;
  String? _errorMessage;
  int _listenerVersion = 0;

  List<BalerTripRecord> get trips => List.unmodifiable(_trips);
  List<BalerTripRecord> get activeTrips =>
      _trips.where((trip) => !trip.isArchived).toList();
  List<BalerTripRecord> get archivedTrips =>
      _trips.where((trip) => trip.isArchived).toList();
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;

  void _handleAuthChange(User? user) {
    _listenerVersion++;
    _tripSubscription?.cancel();
    _tripSubscription = null;
    _trips = [];
    _errorMessage = null;
    _isOffline = false;

    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }
    _listenToTrips();
  }

  void _listenToTrips() {
    final version = ++_listenerVersion;
    _tripSubscription?.cancel();
    _isLoading = _trips.isEmpty;
    _errorMessage = null;
    _isOffline = false;
    notifyListeners();

    _tripSubscription = _tripService.watchTrips().listen(
      (items) {
        if (version != _listenerVersion) return;
        _trips = items;
        _isLoading = false;
        _isOffline = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (version != _listenerVersion) return;
        _isLoading = false;
        _isOffline = true;
        _errorMessage = error.toString();
        notifyListeners();
      },
    );
  }

  void refresh() {
    if (_auth.currentUser == null) {
      _trips = [];
      _isLoading = false;
      _isOffline = false;
      _errorMessage = null;
      notifyListeners();
      return;
    }
    _listenToTrips();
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

  Future<void> archiveTrip(String tripId) =>
      _tripService.setArchived(tripId: tripId, archived: true);

  Future<void> unarchiveTrip(String tripId) =>
      _tripService.setArchived(tripId: tripId, archived: false);

  Future<void> deleteTrip(String tripId) => _tripService.deleteTrip(tripId);

  @override
  void dispose() {
    _authSubscription?.cancel();
    _tripSubscription?.cancel();
    super.dispose();
  }
}
