import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../eo_enes/eo_explore_screen.dart';
import '../eo_enes/eo_place_model.dart';
import '../ne_nehir/ne_widgets.dart';
import 'step3/ab_activity.dart';
import 'step3/ab_add_activity_page.dart';
import 'step3/ab_content_status.dart';
import 'step3/ab_trip_content_provider.dart';
import 'ab_general_style.dart';
import 'ab_ui_components.dart';
import 'ab_preview_data.dart';
import 'ab_place_card.dart';
import 'ab_activity_card.dart';

class PlacesActivitiesPage extends StatelessWidget {
  const PlacesActivitiesPage({super.key, this.savedTrip = false});
  final bool savedTrip;

  void placeholder(BuildContext context, String title) {
    Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => Scaffold(appBar: AppBar(title: Text(title)))));
  }

  Future<void> _selectPlace(BuildContext context, AbTripContentProvider provider) async {
    // Reuses Enes's existing selection callback, without duplicating his API.
    final selected = await Navigator.push<Place>(context, MaterialPageRoute(
      builder: (routeContext) => Scaffold(
          appBar: AppBar(title: const Text('Select a destination')),
          body: ExploreScreen(onPlaceSelected: (place) => Navigator.pop(routeContext, place)),
      ),
    ));
    if (selected != null && context.mounted) await provider.addPlace(selected);
  }

  Future<void> _addActivity(BuildContext context, AbTripContentProvider provider) async {
    final activity = await Navigator.push<AbActivity>(context, MaterialPageRoute(
      builder: (_) => const AddActivityPage(),
    ));
    if (activity != null && context.mounted) await provider.addActivity(activity);
  }

  @override
  Widget build(BuildContext context) {
    final provider = savedTrip ? context.watch<AbTripContentProvider>() : null;
    if (provider != null && (provider.isLoading || provider.loadError != null)) {
      return AbContentStatus(provider: provider);
    }
    final places = provider?.places ?? previewPlaces;
    final activities = provider?.activities ?? previewActivities;
    return Scaffold(
      appBar: savedTrip ? null : AppBar(title: const Text('Places & Activities')),
      body: SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeading(
                        title: 'Places & Activities',
                        action: 'Add Activity',
                        onPressed: () {
                          if (provider == null) {
                            placeholder(context, 'Add Activity');
                          } else if (!provider.saving) {
                            _addActivity(context, provider);
                          }
                        }),
                    if (provider != null && provider.saving) const LinearProgressIndicator(),
                    if (provider?.saveError != null)
                      Text(provider!.saveError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    sectionGap,
                    UiPanel(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('Places on Your Itinerary (${places.length})',
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          const Text(
                              'Historic sites and attractions added to your trip from Explore.',
                              style: TextStyle(color: GeneralStyle.muted)),
                          TextButton.icon(
                              onPressed: provider == null
                                  ? () => placeholder(context, 'Add a Place from Explore')
                                  : provider.saving ? null : () => _selectPlace(context, provider),
                              icon: const Icon(Icons.add_location_alt_outlined),
                              label: const Text('Add a Place from Explore')),
                          if (places.isEmpty) const Text('No saved places yet.'),
                          for (final place in places) ...[
                            PlaceCard(
                              place: place,
                              onDetailsTap: provider == null ? null : () => Navigator.push(
                                context, MaterialPageRoute(builder: (_) => PlaceDetailsScreen(place: place)),
                              ),
                            ),
                            if (provider != null)
                              Row(children: [
                                Expanded(child: CheckboxListTile(
                                  title: const Text('Visited'),
                                  value: place.visited,
                                  onChanged: provider.saving ? null : (value) => provider.markPlace(place.id, value ?? false),
                                )),
                                IconButton(
                                  tooltip: 'Remove place',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: provider.saving ? null : () async {
                                    if (await abConfirmRemove(context, place.name) && context.mounted) {
                                      await provider.removePlace(place.id);
                                    }
                                  },
                                ),
                              ]),
                          ],
                        ])),
                    sectionGap,
                    UiPanel(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('Planned Daily Activities (${activities.length})',
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          const Text(
                              'Daily plans and packing tips for your trip.',
                              style: TextStyle(color: GeneralStyle.muted)),
                          sectionGap,
                          if (activities.isEmpty) const Text('No planned activities yet.'),
                          for (final activity in activities) ...[
                            ActivityPreviewCard(activity: activity),
                            if (provider != null && activity is AbActivity)
                              Row(children: [
                                Expanded(child: CheckboxListTile(
                                  title: const Text('Completed'),
                                  value: activity.done,
                                  onChanged: provider.saving ? null : (value) => provider.markActivity(activity.id, value ?? false),
                                )),
                                IconButton(
                                  tooltip: 'Remove activity',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: provider.saving ? null : () async {
                                    if (await abConfirmRemove(context, activity.name) && context.mounted) {
                                      await provider.removeActivity(activity.id);
                                    }
                                  },
                                ),
                              ]),
                          ],
                        ])),
                  ]))),
    );
  }
}
