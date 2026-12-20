import 'package:flutter/material.dart';
import 'ab_trip_content_provider.dart';

/// Reusable load/retry and confirmation UI for Alara's additional screens.
class AbContentStatus extends StatelessWidget {
  const AbContentStatus({super.key, required this.provider});
  final AbTripContentProvider provider;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: provider.isLoading
          ? const CircularProgressIndicator()
          : Column(mainAxisSize: MainAxisSize.min, children: [
              Text(provider.loadError ?? 'Unable to load details.', textAlign: TextAlign.center),
              TextButton(onPressed: provider.retry, child: const Text('Try again')),
            ]),
    ),
  );
}

Future<bool> abConfirmRemove(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove from trip?'),
        content: Text('Remove "$name"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
        ],
      ),
    ) == true;
