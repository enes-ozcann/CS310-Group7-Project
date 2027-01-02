import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/bc_trip_service.dart';

import '../ab_alara/ab_theme.dart';
import 'bc_shared_widgets.dart';
import '../eo_enes/eo_city_photo.dart';
import 'services/bc_trip_provider.dart';

class ArchivePage extends StatelessWidget {
  const ArchivePage({super.key});

  String _dateLabel(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BalerTripRecord trip,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete trip?'),
        content: Text(
          'Are you sure you want to permanently delete "${trip.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !context.mounted) return;

    try {
      await context.read<BcTripProvider>().deleteTrip(trip.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trip deleted.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete trip: $error')),
      );
    }
  }

  Future<void> _unarchive(
    BuildContext context,
    BalerTripRecord trip,
  ) async {
    try {
      await context
          .read<BcTripProvider>()
          .unarchiveTrip(trip.id);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trip moved back to My Trips.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not restore trip: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BcTripProvider>(
      builder: (context, tripProvider, _) {
        final archivedTrips = tripProvider.archivedTrips;

        if (tripProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (tripProvider.errorMessage != null && !tripProvider.isOffline) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load archived trips.'),
                  const SizedBox(height: 8),
                  Text(
                    tripProvider.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () =>
                        context.read<BcTripProvider>().refresh(),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          children: [
            if (tripProvider.isOffline) ...[
              const _OfflineModeBanner(),
              const SizedBox(height: 12),
            ],
            PageCard(
              padding: const EdgeInsets.all(17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SectionPill('Past Trips Archive'),
                  SizedBox(height: 8),
                  Text(
                    'Completed Trips Archive',
                    style: TextStyle(
                      color: AppColors.navy,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Review your past journeys or move a trip back to My Trips.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (archivedTrips.isEmpty)
              const PageCard(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.archive_outlined,
                      color: AppColors.teal,
                      size: 42,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No archived trips',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Trips you archive will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final trip in archivedTrips) ...[
                _ArchivedTripCard(
                  trip: trip,
                  dateLabel:
                      '${_dateLabel(trip.startDate)} - ${_dateLabel(trip.endDate)}',
                  onUnarchive: () => _unarchive(context, trip),
                  onDelete: () => _confirmDelete(context, trip),
                ),
                const SizedBox(height: 16),
              ],
          ],
        );
      },
    );
  }
}

class _ArchivedTripCard extends StatelessWidget {
  final BalerTripRecord trip;
  final String dateLabel;
  final VoidCallback onUnarchive;
  final VoidCallback onDelete;

  const _ArchivedTripCard({
    required this.trip,
    required this.dateLabel,
    required this.onUnarchive,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                    height: 155,
                    width: double.infinity,
                    child: CityPhotoView(
                      city: trip.destination,
                      country: trip.country,
                      fallback: PlaceholderPhoto(label: trip.title, height: 155),
                    ),
                  ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Archived',
                      style: TextStyle(
                        color: Colors.white,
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
                          shadows: [
                            Shadow(color: Colors.black87, blurRadius: 5),
                          ],
                        ),
                      ),
                      Text(
                        dateLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          shadows: [
                            Shadow(color: Colors.black87, blurRadius: 5),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.title,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F8FB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'INITIAL BUDGET',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${trip.currency}${trip.totalBudget.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: AppColors.navy,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onUnarchive,
                          icon: const Icon(Icons.unarchive_outlined, size: 15),
                          label: const Text(
                            'Unarchive',
                            style: TextStyle(fontSize: 10),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(
                              color: AppColors.cardBorder,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onDelete,
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 15,
                            color: Colors.red,
                          ),
                          label: const Text(
                            'Delete',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.red,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFFFD5D5)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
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


class _OfflineModeBanner extends StatelessWidget {
  const _OfflineModeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DF),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFFFDCA3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.cloud_off_outlined, color: Color(0xFF9A6500), size: 18),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Offline mode: showing previously loaded trips. Changes may not sync until you reconnect.',
              style: TextStyle(
                color: Color(0xFF805400),
                fontSize: 11,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
