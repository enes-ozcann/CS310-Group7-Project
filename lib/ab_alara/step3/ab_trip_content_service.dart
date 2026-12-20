import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'ab_trip_content.dart';

// Reads and saves details on Baler's existing trip document.
class AbTripContentService {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  DocumentReference<Map<String, dynamic>> _document(String tripId) {
    if (_uid == null || FirebaseAuth.instance.currentUser?.uid != _uid || tripId.isEmpty) {
      throw StateError('Sign in and select a saved trip first.');
    }
    return FirebaseFirestore.instance.collection('users').doc(_uid)
        .collection('trips').doc(tripId);
  }

  String newId(String tripId) => _document(tripId).collection('items').doc().id;

  Future<AbTripContent> load(String tripId) async {
    final snapshot = await _document(tripId).get();
    final data = snapshot.data();
    if (data == null) {
      throw StateError('This trip no longer exists.');
    }
    return AbTripContent.fromMap(data);
  }

  Stream<AbTripContent> watch(String tripId) {
    return _document(tripId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) {
        throw StateError('This trip no longer exists.');
      }
      return AbTripContent.fromMap(data);
    });
  }

  // Update one field instead of overwriting the trip or other members' data.
  Future<void> save(String tripId, String field, AbTripContent content) async {
    final data = content.toMap();
    await _document(tripId).update({field: data[field]});
  }
}
