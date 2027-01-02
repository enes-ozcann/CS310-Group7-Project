import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../ab_alara/step3/ab_trip_content.dart';

/// Handles saving and loading trips for the signed-in user.
class BcTripService {
  BcTripService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('You must be signed in to access your trips.');
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _trips =>
      _firestore.collection('users').doc(_uid).collection('trips');

  // Save a new trip and return the ID created by Firestore.
  Future<String> createTrip({
    required String title,
    required String destination,
    required String country,
    required DateTime startDate,
    required DateTime endDate,
    required double totalBudget,
    required String currency,
    String imageUrl = '',
  }) async {
    if (title.trim().isEmpty ||
        destination.trim().isEmpty ||
        country.trim().isEmpty) {
      throw ArgumentError('Trip name, destination, and country are required.');
    }
    if (endDate.isBefore(startDate)) {
      throw ArgumentError('End date cannot be before start date.');
    }
    if (totalBudget < 0) {
      throw ArgumentError('Budget cannot be negative.');
    }

    final doc = _trips.doc();
    final now = DateTime.now();

    await doc.set({
      'title': title.trim(),
      'destination': destination.trim(),
      'country': country.trim(),
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'totalBudget': totalBudget,
      'totalSpent': 0.0,
      'currency': currency,
      'imageUrl': imageUrl,
      'isArchived': false,
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });

    return doc.id;
  }

  // Keep the trip list up to date when something changes in Firestore.
  Stream<List<BalerTripRecord>> watchTrips() {
    return _trips
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BalerTripRecord.fromMap(doc.id, doc.data()))
            .toList());
  }

  Stream<List<BalerTripRecord>> watchActiveTrips() =>
      watchTrips().map((items) => items.where((t) => !t.isArchived).toList());

  Stream<List<BalerTripRecord>> watchArchivedTrips() =>
      watchTrips().map((items) => items.where((t) => t.isArchived).toList());

  Future<List<BalerTripRecord>> getTrips() async {
    final snapshot = await _trips.orderBy('createdAt', descending: true).get();
    return snapshot.docs
        .map((doc) => BalerTripRecord.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<void> setArchived({
    required String tripId,
    required bool archived,
  }) {
    return _trips.doc(tripId).update({
      'isArchived': archived,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteTrip(String tripId) => _trips.doc(tripId).delete();

  Future<void> updateTrip({
    required String tripId,
    String? title,
    String? destination,
    String? country,
    DateTime? startDate,
    DateTime? endDate,
    double? totalBudget,
    String? currency,
    String? imageUrl,
  }) async {
    final data = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (title != null) data['title'] = title.trim();
    if (destination != null) data['destination'] = destination.trim();
    if (country != null) data['country'] = country.trim();
    if (startDate != null) {
      data['startDate'] = Timestamp.fromDate(startDate);
    }
    if (endDate != null) data['endDate'] = Timestamp.fromDate(endDate);
    if (totalBudget != null) {
      if (totalBudget < 0) throw ArgumentError('Budget cannot be negative.');
      data['totalBudget'] = totalBudget;
    }
    if (currency != null) data['currency'] = currency;
    if (imageUrl != null) data['imageUrl'] = imageUrl;

    await _trips.doc(tripId).update(data);
  }
}

/// The trip information needed by the My Trips and Archive pages.
class BalerTripRecord {
  const BalerTripRecord({
    required this.id,
    required this.title,
    required this.destination,
    required this.country,
    required this.startDate,
    required this.endDate,
    required this.totalBudget,
    required this.currency,
    required this.imageUrl,
    required this.isArchived,
    this.totalSpent = 0.0,
    this.createdAt,
    this.updatedAt,
    this.content,
  });

  final String id;
  final String title;
  final String destination;
  final String country;
  final DateTime startDate;
  final DateTime endDate;
  final double totalBudget;
  final double totalSpent;
  final String currency;
  final String imageUrl;
  final bool isArchived;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final AbTripContent? content;

  int get daysToGo {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tripDay = DateTime(startDate.year, startDate.month, startDate.day);
    return tripDay.difference(today).inDays;
  }

  factory BalerTripRecord.fromMap(String id, Map<String, dynamic> map) {
    return BalerTripRecord(
      id: id,
      title: map['title'] as String? ?? '',
      destination: map['destination'] as String? ?? '',
      country: map['country'] as String? ?? '',
      startDate: _date(map['startDate']) ?? DateTime.now(),
      endDate: _date(map['endDate']) ?? DateTime.now(),
      totalBudget: (map['totalBudget'] as num?)?.toDouble() ?? 0.0,
      totalSpent: (map['totalSpent'] as num?)?.toDouble() ?? 0.0,
      currency: map['currency'] as String? ?? '€',
      imageUrl: map['imageUrl'] as String? ?? '',
      isArchived: map['isArchived'] as bool? ?? false,
      createdAt: _date(map['createdAt']),
      updatedAt: _date(map['updatedAt']),
      content: AbTripContent.fromMap(map),
    );
  }

  static DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
