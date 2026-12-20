import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../eo_enes/eo_overview_screen.dart';
import '../../ss_seyma/ss_budget_tab.dart';
import '../../ss_seyma/ss_trip_model.dart';
import '../ab_packing_checklist_page.dart';
import '../ab_places_activities_page.dart';
import '../ab_dark_theme.dart';
import 'ab_trip_content_provider.dart';

/// Additional entry to a saved trip. Reuses the team's overview and budget
/// widgets; the new packing/itinerary tabs read and write real saved details.
class AbPlannerHub extends StatefulWidget {
  const AbPlannerHub({super.key, required this.trip, required this.durationDays});
  final Trip trip;
  final int durationDays;

  @override
  State<AbPlannerHub> createState() => _AbPlannerHubState();
}

class _AbPlannerHubState extends State<AbPlannerHub> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 4, vsync: this, initialIndex: 1);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => AbTripContentProvider(trip: widget.trip, durationDays: widget.durationDays),
    child: Consumer<AbTripContentProvider>(
        builder: (context, provider, _) => Scaffold(
          appBar: AppBar(
            title: Text(widget.trip.title),
            actions: const [AbThemeToggle()],
            bottom: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: const [
                Tab(icon: Icon(Icons.cloud_outlined), text: 'Overview'),
                Tab(icon: Icon(Icons.checklist), text: 'Packing'),
                Tab(icon: Icon(Icons.place_outlined), text: 'Places & Activities'),
                Tab(icon: Icon(Icons.account_balance_wallet_outlined), text: 'Budget'),
              ],
            ),
          ),
          body: TabBarView(controller: _tabs, children: [
            OverviewScreen(
              trip: widget.trip,
              onPackTap: () => _tabs.animateTo(1),
              onBudgetTap: () => _tabs.animateTo(3),
            ),
            const PackingChecklistPage(savedTrip: true),
            const PlacesActivitiesPage(savedTrip: true),
            BudgetTab(trip: widget.trip),
          ]),
        ),
    ),
  );
}
