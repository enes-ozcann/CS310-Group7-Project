import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ab_alara/ab_theme.dart';
import '../ne_nehir/ne_widgets.dart';
import 'eo_place_card.dart';
import 'eo_place_model.dart';
import 'providers/eo_explore_provider.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, this.onPlaceSelected});

  final void Function(Place)? onPlaceSelected;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController(
    text: 'Istanbul',
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<ExploreProvider>();
      if (!provider.hasSearched) {
        provider.searchPlaces(_searchController.text);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDetails(Place place) {
    if (widget.onPlaceSelected != null) {
      widget.onPlaceSelected!(place);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => PlaceDetailsScreen(place: place)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExploreProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Explore Destinations')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Discover Destinations', style: AppText.heading),
              const SizedBox(height: 6),
              const Text(
                'Search cities for your next journey.',
                style: AppText.body,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search a city...',
                  prefixIcon: const Icon(Icons.search, color: AppColors.teal),
                  suffixIcon: IconButton(
                    tooltip: 'Search',
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () =>
                        provider.searchPlaces(_searchController.text),
                  ),
                ),
                onSubmitted: provider.searchPlaces,
              ),
              const SizedBox(height: 12),
              Text(
                '${provider.places.length} destinations found',
                style: AppText.caption,
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildContent(provider)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ExploreProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(provider.errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => provider.searchPlaces(_searchController.text),
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (provider.hasSearched && provider.places.isEmpty) {
      return const Center(
        child: Text(
          'No destinations found. Try another city name.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.builder(
      itemCount: provider.places.length,
      itemBuilder: (context, index) {
        final place = provider.places[index];
        return PlaceCard(place: place, onDetailsTap: () => _openDetails(place));
      },
    );
  }
}
