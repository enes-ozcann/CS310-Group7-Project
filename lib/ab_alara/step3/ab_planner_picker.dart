import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../bc_baler/services/bc_trip_provider.dart';
import '../../bc_baler/services/bc_trip_service.dart';
import 'ab_planner_hub.dart';
import '../ab_dark_theme.dart';
import 'ab_trip_adapter.dart';
import 'ab_trip_content.dart';
import 'ab_trip_content_service.dart';

/// Selects an existing trip without duplicating Baler's creation/archive UI.
class AbPlannerPicker extends StatelessWidget {
  const AbPlannerPicker({super.key});

  @override
  Widget build(BuildContext context) {
      final provider = context.watch<BcTripProvider>();
      return Scaffold(
        appBar: AppBar(title: const Text('Trip planner'), actions: const [AbThemeToggle()]),
        body: provider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : provider.errorMessage != null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(provider.errorMessage!),
                TextButton(onPressed: provider.refresh, child: const Text('Retry')),
              ]))
            : provider.activeTrips.isEmpty
              ? const Center(child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Create a trip in My Trips first, then return here to plan it.', textAlign: TextAlign.center),
                ))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final record in provider.activeTrips)
                      _AbTripPickCard(key: ValueKey(record.id), record: record),
                  ],
                ),
      );
  }
}

class _AbTripPickCard extends StatefulWidget {
  const _AbTripPickCard({super.key, required this.record});
  final BalerTripRecord record;

  @override
  State<_AbTripPickCard> createState() => _AbTripPickCardState();
}

class _AbTripPickCardState extends State<_AbTripPickCard> {
  late final Stream<AbTripContent> _content = AbTripContentService().watch(widget.record.id);

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    return Card(child: StreamBuilder<AbTripContent>(
      stream: _content,
      builder: (context, snapshot) {
        final content = snapshot.data;
        final packed = content?.packing.where((item) => item.packed).length;
        final total = content?.packing.length;
        return ListTile(
          leading: const Icon(Icons.luggage_outlined),
          title: Text(record.title),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${record.destination}, ${record.country}'),
            Text(snapshot.hasError ? 'Packing details unavailable'
                : content == null ? 'Loading packing details…'
                : '$packed/$total packed · ${content.places.length} saved destinations'),
            if (content != null) LinearProgressIndicator(value: total == 0 ? 0.0 : packed! / total!),
          ]),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AbPlannerHub(
            trip: AbTripAdapter.toTrip(record), durationDays: AbTripAdapter.days(record),
          ))),
        );
      },
    ));
  }
}
