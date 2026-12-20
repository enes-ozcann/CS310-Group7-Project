import '../../eo_enes/eo_weather_model.dart';
import 'ab_activity.dart';
import 'ab_packing_item.dart';

/// Deterministic suggestions. Weather is optional and never fabricated.
List<AbPackingItem> buildPackingSuggestions({
  required int days,
  required List<AbActivity> activities,
  Weather? weather,
}) {
  final result = [
    AbPackingItem('Travel documents', 'Documents', suggestion: 'Trip essentials'),
    AbPackingItem('Phone charger', 'Electronics', suggestion: 'Trip essentials'),
    AbPackingItem('T-shirt', 'Clothing',
        quantity: days.clamp(1, 14).toInt(), suggestion: 'Trip duration'),
  ];
  if (weather != null) {
    final code = weather.weatherCode;
    if ((code >= 51 && code <= 67) || (code >= 80 && code <= 99)) {
      result.add(AbPackingItem('Umbrella', 'Trip Essentials', suggestion: 'Current destination weather'));
    }
    if (weather.minTemperature < 12) {
      result.add(AbPackingItem('Warm jacket', 'Clothing', suggestion: 'Current destination weather'));
    }
    if (weather.maxTemperature >= 24 || (code >= 0 && code <= 1)) {
      result.add(AbPackingItem('Sunscreen', 'Personal Care', suggestion: 'Current destination weather'));
    }
  }
  final walking = activities.any((activity) {
    final label = '${activity.name} ${activity.type}'.toLowerCase();
    return label.contains('walk') || label.contains('hik') || label.contains('tour');
  });
  if (walking) {
    result.add(AbPackingItem('Comfortable walking shoes', 'Clothing', suggestion: 'Planned activity'));
  }
  return result;
}
