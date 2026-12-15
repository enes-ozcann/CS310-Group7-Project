import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/eo_weather_provider.dart';

class WeatherCard extends StatefulWidget {
  final String city;

  const WeatherCard({super.key, required this.city});

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WeatherProvider>().loadWeather(widget.city);
    });
  }

  @override
  void didUpdateWidget(covariant WeatherCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.city != widget.city) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<WeatherProvider>().loadWeather(widget.city);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeatherProvider>();
    final weather = provider.weather;

    if (provider.isLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (provider.errorMessage != null || weather == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                provider.errorMessage ?? 'Weather data is not available.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => provider.loadWeather(widget.city),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(weather.symbol, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 8),
            Text(
              weather.city,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            Text(
              '${weather.temperature.round()}°C - ${weather.condition}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                Text('High: ${weather.maxTemperature.round()}°C'),
                Text('Low: ${weather.minTemperature.round()}°C'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
