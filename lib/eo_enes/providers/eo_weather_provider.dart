import 'package:flutter/material.dart';

import '../eo_weather_model.dart';
import '../services/eo_weather_service.dart';

class WeatherProvider extends ChangeNotifier {
  final WeatherService _service = WeatherService();

  Weather? weather;
  bool isLoading = false;
  String? errorMessage;

  Future<void> loadWeather(String city) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      weather = await _service.fetchWeather(city);
    } catch (_) {
      weather = null;
      errorMessage = 'Weather could not be loaded. Please try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
