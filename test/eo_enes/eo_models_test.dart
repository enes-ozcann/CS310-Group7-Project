import 'package:flutter_test/flutter_test.dart';
import 'package:smartpackapp/eo_enes/eo_place_model.dart';
import 'package:smartpackapp/eo_enes/eo_weather_model.dart';

void main() {
  test('Place parses an Open-Meteo location response', () {
    final place = Place.fromJson({
      'id': 745044,
      'name': 'Istanbul',
      'country': 'Türkiye',
      'admin1': 'Istanbul',
      'latitude': 41.01384,
      'longitude': 28.94966,
      'population': 14804116,
    });

    expect(place.name, 'Istanbul');
    expect(place.latitude, 41.01384);
    expect(place.country, 'Türkiye');
    expect(place.toJson()['population'], 14804116);
    expect(Place.fromJson(place.toJson()).city, 'Istanbul');
  });

  test('Weather parses current and daily values', () {
    final weather = Weather.fromJson({
      'current': {'temperature_2m': 18.4, 'weather_code': 2},
      'daily': {
        'temperature_2m_max': [21.0],
        'temperature_2m_min': [12.5],
      },
    }, 'Istanbul');

    expect(weather.temperature, 18.4);
    expect(weather.maxTemperature, 21.0);
    expect(weather.condition, 'Partly cloudy');
    expect(Weather.fromJson(weather.toJson()).city, 'Istanbul');
  });

  test('Missing JSON fields use safe defaults', () {
    final place = Place.fromJson({});
    final weather = Weather.fromJson({}, 'Unknown');

    expect(place.name, 'Unknown destination');
    expect(weather.temperature, 0);
    expect(weather.condition, 'Unknown');
  });
}
