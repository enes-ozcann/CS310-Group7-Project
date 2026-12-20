class Weather {
  final String city;
  final double temperature;
  final double maxTemperature;
  final double minTemperature;
  final int weatherCode;

  const Weather({
    required this.city,
    required this.temperature,
    required this.maxTemperature,
    required this.minTemperature,
    required this.weatherCode,
  });

  factory Weather.fromJson(Map<String, dynamic> json, [String? city]) {
    final current = json['current'] as Map<String, dynamic>? ?? {};
    final daily = json['daily'] as Map<String, dynamic>? ?? {};
    final maximums = daily['temperature_2m_max'] as List<dynamic>? ?? [];
    final minimums = daily['temperature_2m_min'] as List<dynamic>? ?? [];

    return Weather(
      city: city ?? json['city']?.toString() ?? '',
      temperature: (current['temperature_2m'] as num?)?.toDouble() ?? 0,
      maxTemperature: maximums.isNotEmpty
          ? (maximums.first as num?)?.toDouble() ?? 0
          : 0,
      minTemperature: minimums.isNotEmpty
          ? (minimums.first as num?)?.toDouble() ?? 0
          : 0,
      weatherCode: (current['weather_code'] as num?)?.toInt() ?? -1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'city': city,
      'current': {'temperature_2m': temperature, 'weather_code': weatherCode},
      'daily': {
        'temperature_2m_max': [maxTemperature],
        'temperature_2m_min': [minTemperature],
      },
    };
  }

  String get condition {
    if (weatherCode < 0) return 'Unknown';
    if (weatherCode == 0) return 'Clear sky';
    if (weatherCode <= 3) return 'Partly cloudy';
    if (weatherCode <= 48) return 'Foggy';
    if (weatherCode <= 67) return 'Rainy';
    if (weatherCode <= 77) return 'Snowy';
    if (weatherCode <= 82) return 'Rain showers';
    if (weatherCode <= 99) return 'Thunderstorm';
    return 'Unknown';
  }

  String get symbol {
    if (weatherCode < 0) return '🌡';
    if (weatherCode == 0) return '☀';
    if (weatherCode <= 3) return '⛅';
    if (weatherCode <= 48) return '🌫';
    if (weatherCode <= 67) return '🌧';
    if (weatherCode <= 77) return '❄';
    if (weatherCode <= 82) return '🌧';
    if (weatherCode <= 99) return '⛈';
    return '🌡';
  }
}
