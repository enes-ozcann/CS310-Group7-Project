import 'dart:convert';

import 'package:http/http.dart' as http;

import '../eo_place_model.dart';

class ExploreService {
  static const String _baseUrl =
      'https://geocoding-api.open-meteo.com/v1/search';

  Future<List<Place>> searchPlaces(String query) async {
    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'name': query.trim(),
        'count': '10',
        'language': 'en',
        'format': 'json',
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Destination request failed (${response.statusCode}).');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final results = json['results'] as List<dynamic>? ?? [];
    return results
        .whereType<Map<String, dynamic>>()
        .map(Place.fromJson)
        .toList();
  }
}
