import 'package:flutter/material.dart';

import 'step3/ab_planner_picker.dart';
import 'ab_dark_theme.dart';

// Adds Alara's controls above the original AppShell without editing it.
class AbPlannerExtension extends StatelessWidget {
  const AbPlannerExtension({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: FilledButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AbPlannerPicker()),
          ),
          icon: const Icon(Icons.checklist_rounded),
          label: const Text('Open trip planner'),
        ),
        actions: const [AbThemeToggle()],
      ),
      body: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: child,
      ),
    );
  }
}
