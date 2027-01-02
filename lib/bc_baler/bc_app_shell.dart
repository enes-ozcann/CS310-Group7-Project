import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../eo_enes/eo_explore_screen.dart';
import 'bc_my_trips_page.dart';
import 'bc_archive_page.dart';
import 'bc_new_trip_page.dart';
import 'bc_shared_widgets.dart';
import 'services/bc_tab_preference_service.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selectedIndex = 1;
  String? _currentUserId;
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _restoreSelectedTab();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      (user) async {
        if (user == null) {
          final previousUserId = _currentUserId;
          _currentUserId = null;
          if (previousUserId != null) {
            await BcTabPreferenceService.resetSelectedTab(previousUserId);
          }
          if (mounted) setState(() => selectedIndex = 1);
          return;
        }

        if (_currentUserId != user.uid) {
          _currentUserId = user.uid;
          await _restoreSelectedTab();
        }
      },
    );
  }

  Future<void> _restoreSelectedTab() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final savedIndex =
        await BcTabPreferenceService.getSelectedTab(userId);

    if (!mounted || FirebaseAuth.instance.currentUser?.uid != userId) {
      return;
    }

    if (savedIndex != null && savedIndex >= 0 && savedIndex <= 2) {
      setState(() => selectedIndex = savedIndex);
    }
  }

  void openTab(int index) {
    if (index < 0 || index > 2) return;

    setState(() => selectedIndex = index);

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      BcTabPreferenceService.saveSelectedTab(userId, index);
    }
  }

  void _openNewTrip() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Plan New Trip')),
          body: NewTripPage(onBack: () => Navigator.pop(context)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      // 0: Explore (Enes & Nehir)
      const ExploreScreen(),
      // 1: My Trips (Baler, leading to Hub)
      MyTripsPage(onCreateTrip: _openNewTrip),
      // 2: Archive (Baler)
      const ArchivePage(),
    ];

    return Scaffold(
      appBar: const SmartPackAppBar(),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: selectedIndex.clamp(0, pages.length - 1),
          children: pages,
        ),
      ),
      bottomNavigationBar: SmartPackBottomNav(
        selectedIndex: selectedIndex.clamp(0, 2),
        onTap: openTab,
      ),
    );
  }
}
