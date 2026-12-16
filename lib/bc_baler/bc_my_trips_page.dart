import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/bc_trip_service.dart';

import '../ab_alara/ab_preview_data.dart';
import '../ab_alara/ab_theme.dart';
import '../ss_seyma/ss_trip_model.dart';
import 'bc_shared_widgets.dart';
import 'bc_trip_detail_hub_screen.dart';
import 'services/bc_trip_provider.dart';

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
      expenses: [],
      packingList: createPackingItems(),
      savedPlaces: previewPlaces,
      itinerary: const [],
      currentTemp: 0,
      weatherCondition: 'Weather unavailable',
      weatherTips: const [],
      isArchived: record.isArchived,
    );
  }

  void _openTripDetail(Trip trip) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TripDetailHubScreen(trip: trip),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BcTripProvider>(
      builder: (context, tripProvider, _) {
        final trips = tripProvider.activeTrips;

        return Stack(
          children: [
            if (tripProvider.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (tripProvider.errorMessage != null)
              _MessageState(
                message: 'Could not load your trips.',
                detail: tripProvider.errorMessage!,
                onRetry: () => context.read<BcTripProvider>().refresh(),
              )
            else if (trips.isEmpty)
              _EmptyTripsState(onCreateTrip: widget.onCreateTrip)
            else
              ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 95),
                children: [
                  _HeaderCard(onCreateTrip: widget.onCreateTrip),
                  const SizedBox(height: 18),
                  for (final record in trips) ...[
                    _ActiveTripCard(
                      trip: _toSharedTrip(record),
                      onTap: () => _openTripDetail(_toSharedTrip(record)),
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
  final VoidCallback onTap;

  const _ActiveTripCard({required this.trip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final packed = trip.packedCount;
    final totalPack = trip.packingList.length;
    final packRatio = totalPack > 0 ? packed / totalPack : 0.0;
    final budgetStr =
        '${trip.currency}${trip.totalSpent.toStringAsFixed(0)} / ${trip.currency}${trip.totalBudget.toStringAsFixed(0)}';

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
                  PlaceholderPhoto(label: trip.title, height: 166),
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
