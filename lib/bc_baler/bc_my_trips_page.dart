import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ab_alara/ab_theme.dart';
import '../ss_seyma/ss_trip_model.dart';
import 'bc_shared_widgets.dart';
import '../eo_enes/eo_city_photo.dart';
import '../ab_alara/step3/ab_planner_hub.dart';
import '../ab_alara/step3/ab_trip_adapter.dart';
import 'services/bc_trip_provider.dart';
import 'services/bc_trip_service.dart';

class MyTripsPage extends StatefulWidget {
  final VoidCallback onCreateTrip;

  const MyTripsPage({super.key, required this.onCreateTrip});

  @override
  State<MyTripsPage> createState() => _MyTripsPageState();
}

class _MyTripsPageState extends State<MyTripsPage> {
  String _dateLabel(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  Trip _toSharedTrip(BalerTripRecord record) {
    return Trip(
      id: record.id,
      title: record.title,
      destination: record.destination,
      country: record.country,
      startDate: _dateLabel(record.startDate),
      endDate: _dateLabel(record.endDate),
      daysToGo: record.daysToGo,
      imageUrl: record.imageUrl,
      totalBudget: record.totalBudget,
      currency: record.currency,
      // Expense records will be connected with the existing budget data.
      expenses: [],
      packingList: record.content?.packing.toList() ?? [],
      savedPlaces: record.content?.places.toList() ?? [],
      itinerary: [],
      currentTemp: 0,
      weatherCondition: 'Weather unavailable',
      weatherTips: const [],
      isArchived: record.isArchived,
    );
  }

  void _openTripDetail(BalerTripRecord record) {
    Trip trip = AbTripAdapter.toTrip(record);
    int days = AbTripAdapter.days(record);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AbPlannerHub(
          trip: trip,
          durationDays: days,
        ),
      ),
    );
  }

  Future<void> _archiveTrip(String tripId) async {
    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive trip?'),
        content: const Text(
          'This trip will be moved from My Trips to your Archive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (shouldArchive != true || !mounted) return;

    try {
      await context.read<BcTripProvider>().archiveTrip(tripId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trip moved to Archive.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not archive trip: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BcTripProvider>(
      builder: (context, tripProvider, _) {
        final trips = tripProvider.activeTrips;

        return Stack(
          children: [
            if (tripProvider.isLoading && trips.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (tripProvider.errorMessage != null && !tripProvider.isOffline)
              _MessageState(
                message: 'Could not load your trips.',
                detail: tripProvider.errorMessage!,
                onRetry: () => context.read<BcTripProvider>().refresh(),
              )
            else if (trips.isEmpty)
              Column(
                children: [
                  if (tripProvider.isOffline) const _OfflineModeBanner(),
                  Expanded(child: _EmptyTripsState(onCreateTrip: widget.onCreateTrip)),
                ],
              )
            else
              ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 95),
                children: [
                  if (tripProvider.isOffline) ...[
                    const _OfflineModeBanner(),
                    const SizedBox(height: 12),
                  ],
                  _HeaderCard(onCreateTrip: widget.onCreateTrip),
                  const SizedBox(height: 18),
                  for (final record in trips) ...[
                    _ActiveTripCard(
                      trip: _toSharedTrip(record),
                      totalSpent: record.totalSpent,
                      onTap: () => _openTripDetail(record),
                      onArchive: () => _archiveTrip(record.id),
                    ),
                    const SizedBox(height: 18),
                  ],
                ],
              ),
            Positioned(
              right: 18,
              bottom: 20,
              child: FloatingActionButton(
                onPressed: widget.onCreateTrip,
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                child: const Icon(Icons.add, size: 30),
              ),
            ),
          ],
        );
      },
    );
  }
}


class _OfflineModeBanner extends StatelessWidget {
  const _OfflineModeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFFFD98A)),
      ),
      child: const Row(
        children: [
          Icon(Icons.cloud_off_outlined, color: Color(0xFF946200), size: 19),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Offline mode — showing previously loaded trips.',
              style: TextStyle(
                color: Color(0xFF765000),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final VoidCallback onCreateTrip;

  const _HeaderCard({required this.onCreateTrip});

  @override
  Widget build(BuildContext context) {
    return PageCard(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionPill('My Trips', light: false),
          const SizedBox(height: 8),
          const Text(
            'Planned & Active\nJourneys',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 23,
              height: 1.08,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Manage all your trips, packing progress, and budget from a single screen.',
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onCreateTrip,
              icon: const Icon(Icons.add, size: 17),
              label: const Text('Plan New Trip'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTripsState extends StatelessWidget {
  final VoidCallback onCreateTrip;

  const _EmptyTripsState({required this.onCreateTrip});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.luggage_outlined, size: 52, color: AppColors.teal),
            const SizedBox(height: 14),
            const Text(
              'No trips yet',
              style: TextStyle(
                color: AppColors.navy,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Create your first trip and it will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreateTrip,
              icon: const Icon(Icons.add),
              label: const Text('Plan New Trip'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final String message;
  final String detail;
  final VoidCallback onRetry;

  const _MessageState({
    required this.message,
    required this.detail,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}

class _ActiveTripCard extends StatelessWidget {
  final Trip trip;
  final double totalSpent;
  final VoidCallback onTap;
  final VoidCallback onArchive;

  const _ActiveTripCard({
    required this.trip,
    required this.totalSpent,
    required this.onTap,
    required this.onArchive,
  });

  @override
  Widget build(BuildContext context) {
    final packed = trip.packedCount;
    final totalPack = trip.packingList.length;
    final packRatio = totalPack > 0 ? packed / totalPack : 0.0;
    final budgetStr =
        '${trip.currency}${totalSpent.toStringAsFixed(0)} / ${trip.currency}${trip.totalBudget.toStringAsFixed(0)}';

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  SizedBox(
                    height: 166,
                    width: double.infinity,
                    child: CityPhotoView(
                      city: trip.destination,
                      country: trip.country,
                      fallback: PlaceholderPhoto(label: trip.title, height: 166),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '✦ Active Trip',
                        style: TextStyle(
                          color: AppColors.tealDark,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 5,
                    right: 5,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Archive trip',
                        onPressed: onArchive,
                        icon: const Icon(
                          Icons.archive_outlined,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 13,
                    bottom: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${trip.destination}, ${trip.country}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            shadows: [Shadow(color: Colors.black87, blurRadius: 5)],
                          ),
                        ),
                        Text(
                          '${trip.startDate} - ${trip.endDate}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            shadows: [Shadow(color: Colors.black87, blurRadius: 5)],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F8FB),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.luggage, color: AppColors.teal, size: 16),
                            const SizedBox(width: 7),
                            const Text(
                              'Packing Progress:',
                              style: TextStyle(color: AppColors.muted, fontSize: 11),
                            ),
                            Text(
                              '$packed/$totalPack Items (${(packRatio * 100).round()}%)',
                              style: const TextStyle(
                                color: AppColors.tealDark,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        LinearProgressIndicator(
                          value: packRatio,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(10),
                          color: AppColors.teal,
                          backgroundColor: const Color(0xFFDCEBE8),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: AppColors.teal,
                        size: 17,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'BUDGET STATUS',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            budgetStr,
                            style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4F8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${trip.savedPlaces.length} Places • ${trip.weatherCondition}',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onTap,
                      icon: const Icon(Icons.arrow_forward, size: 16),
                      label: const Text(
                        'Open Trip Hub (Weather, Pack, Budget)',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
