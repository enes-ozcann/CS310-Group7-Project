import 'dart:convert';

import 'package:http/http.dart' as http;

import '../eo_weather_model.dart';
import 'eo_explore_service.dart';

class WeatherService {
  final ExploreService _exploreService = ExploreService();

  Future<Weather> fetchWeather(String city) async {
    final places = await _exploreService.searchPlaces(city);
    if (places.isEmpty) {
      throw Exception('Destination not found.');
    }

    final place = places.first;
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': place.latitude.toString(),
      'longitude': place.longitude.toString(),
      'current': 'temperature_2m,weather_code',
      'daily': 'temperature_2m_max,temperature_2m_min',
      'timezone': 'auto',
      'forecast_days': '1',
    });

    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Weather request failed (${response.statusCode}).');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return Weather.fromJson(json, place.name);
  }
}
