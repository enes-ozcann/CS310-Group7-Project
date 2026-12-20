import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../eo_enes/eo_weather_model.dart';
import '../eo_enes/services/eo_weather_service.dart';
import 'step3/ab_content_status.dart';
import 'step3/ab_packing_item.dart';
import 'step3/ab_packing_suggestions.dart';
import 'step3/ab_trip_content_provider.dart';
import 'ab_theme.dart';
import 'ab_general_style.dart';
import 'ab_ui_components.dart';
import 'ab_packing_item_model.dart';
import 'ab_preview_data.dart';
import 'ab_add_item_page.dart';
import 'ab_packing_item_card.dart';

class PackingChecklistPage extends StatefulWidget {
  final List<PackingPreviewItem>? initialItems;

  final bool savedTrip;

  const PackingChecklistPage({super.key, this.initialItems, this.savedTrip = false});

  @override
  State<PackingChecklistPage> createState() => _PackingChecklistPageState();
}

class _PackingChecklistPageState extends State<PackingChecklistPage> {
  String category = 'All';
  String status = 'All';
  bool suggesting = false;
  late final List<PackingPreviewItem> items;

  @override
  void initState() {
    super.initState();
    items = widget.initialItems ?? (widget.savedTrip ? [] : createPackingItems());
  }

  Future<void> addItem() async {
    if (widget.savedTrip && context.read<AbTripContentProvider>().saving) return;
    final item = await Navigator.push<PackingPreviewItem>(
        context, MaterialPageRoute(builder: (_) => const AddItemPage()));
    if (item == null || !mounted) return;
    if (widget.savedTrip) {
      await context.read<AbTripContentProvider>().addItem(AbPackingItem.fromPreview(item));
    } else {
      setState(() => items.add(item));
    }
  }

  Future<void> _suggest() async {
    final provider = context.read<AbTripContentProvider>();
    setState(() => suggesting = true);
    Weather? weather;
    try {
      weather = await WeatherService().fetchWeather(provider.trip.destination);
    } catch (_) {
      // Duration and activity suggestions remain available without weather.
    }
    if (!mounted) return;
    setState(() => suggesting = false);
    final existing = provider.items.map((item) => item.name.trim().toLowerCase()).toSet();
    final available = buildPackingSuggestions(
      days: provider.durationDays,
      activities: provider.activities,
      weather: weather,
    ).where((item) => !existing.contains(item.name.trim().toLowerCase())).toList();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
          title: const Text('Suggested items'),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(weather == null
                  ? 'Weather unavailable. Using trip duration and activities.'
                  : 'Using trip duration, activities and current destination weather, not a future-trip forecast.'),
                if (available.isEmpty) const Text('Your list already includes these suggestions.'),
                for (final item in available)
                  ListTile(
                    title: Text(item.name),
                    subtitle: Text('${item.suggestion} · Qty ${item.quantity}'),
                  ),
              ],
            )),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: available.isEmpty ? null : () => Navigator.pop(context, true),
                child: const Text('Add suggestions')),
          ],
      ),
    );
    if (accepted == true && mounted) await provider.addSuggestions(available);
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.savedTrip ? context.watch<AbTripContentProvider>() : null;
    if (provider != null && (provider.isLoading || provider.loadError != null)) {
      return AbContentStatus(provider: provider);
    }
    final currentItems = provider?.items ?? items;
    final packed = currentItems.where((item) => item.packed).length;
    final progress = currentItems.isEmpty ? 0.0 : packed / currentItems.length;
    final visible = currentItems
        .where((item) =>
            (category == 'All' || item.category == category) &&
            (status == 'All' ||
                (status == 'Packed' ? item.packed : !item.packed)))
        .toList();
    return Scaffold(
      body: SafeArea(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeading(
                        title: 'Packing Checklist',
                        action: 'Add Item',
                        onPressed: addItem),
                    if (provider != null) ...[
                      TextButton.icon(
                        onPressed: provider.saving || suggesting ? null : _suggest,
                        icon: const Icon(Icons.auto_awesome_outlined),
                        label: Text(suggesting ? 'Loading suggestions…' : 'Suggest items'),
                      ),
                      if (provider.saving) const LinearProgressIndicator(),
                      if (provider.saveError != null)
                        Text(provider.saveError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                    sectionGap,
                    UiPanel(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text('PACKING PROGRESS',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: GeneralStyle.muted)),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(child: Text('$packed of ${currentItems.length} packed',
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.bold))),
                            Text('${(progress * 100).round()}%',
                                style: const TextStyle(
                                    color: AppColors.teal,
                                    fontWeight: FontWeight.w600)),
                          ]),
                          const SizedBox(height: 8),
                          ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 8,
                                  backgroundColor: const Color(0xFFE3EDE9),
                                  valueColor: const AlwaysStoppedAnimation(
                                      AppColors.teal))),
                        ])),
                    sectionGap,
                    SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: [
                          for (final name in ['All', ...packingCategories])
                            Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterButton(
                                    label: name,
                                    selected: category == name,
                                    onPressed: () =>
                                        setState(() => category = name)))
                        ])),
                    const SizedBox(height: 8),
                    Wrap(runSpacing: 8, children: [
                      for (final name in ['All', 'Packed', 'Unpacked'])
                        Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterButton(
                                label: name,
                                selected: status == name,
                                onPressed: () => setState(() => status = name)))
                    ]),
                    sectionGap,
                    if (visible.isEmpty)
                      const UiPanel(
                          child: Center(
                              child: Text('No items match the selected filter.',
                                  style: TextStyle(color: GeneralStyle.muted))))
                    else
                      for (final item in visible)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: PackingItemCard(
                                item: item,
                                onPacked: (value) async {
                                  if (provider != null && item is AbPackingItem) {
                                    if (!provider.saving) await provider.changeItem(item.id, packed: value ?? false);
                                  } else {
                                    setState(() => item.packed = value ?? false);
                                  }
                                },
                                onMinus: () async {
                                  if (item.quantity <= 1) return;
                                  if (provider != null && item is AbPackingItem) {
                                    if (!provider.saving) await provider.changeItem(item.id, quantityDelta: -1);
                                  } else {
                                    setState(() => item.quantity--);
                                  }
                                },
                                onPlus: () async {
                                  if (provider != null && item is AbPackingItem) {
                                    if (!provider.saving) await provider.changeItem(item.id, quantityDelta: 1);
                                  } else {
                                    setState(() => item.quantity++);
                                  }
                                },
                                onRemove: () async {
                                  if (provider != null && item is AbPackingItem) {
                                    if (!provider.saving && await abConfirmRemove(context, item.name) && context.mounted) {
                                      await provider.removeItem(item.id);
                                    }
                                  } else {
                                    setState(() => items.remove(item));
                                  }
                                })),
                  ]))),
    );
  }
}
