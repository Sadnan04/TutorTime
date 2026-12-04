import 'package:flutter/material.dart';

import '../../../../core/providers/auth_scope.dart';
import '../../../../core/providers/availability_scope.dart';
import '../../../../core/providers/booking_scope.dart';
import '../../../../core/providers/slot_scope.dart';
import '../../../../core/providers/tutor_discovery_scope.dart';
import 'role_navigation.dart';

class DashboardDestination {
  const DashboardDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.page,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;
}

class DashboardShell extends StatefulWidget {
  const DashboardShell({
    super.key,
    required this.title,
    required this.destinations,
  }) : assert(destinations.length == 4);

  final String title;
  final List<DashboardDestination> destinations;

  static void selectTabOf(BuildContext context, int index) {
    context
        .findAncestorStateOfType<_DashboardShellState>()
        ?._onDestinationSelected(index);
  }

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _selectedIndex = 0;

  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Future<void> _handleLogout() async {
    final auth = AuthScope.maybeOf(context);

    if (auth == null) return;

    final success = await auth.signOut();

    if (!mounted) return;

    if (success) {
      TutorDiscoveryScope.maybeOf(context)?.reset();
      AvailabilityScope.maybeOf(context)?.reset();
      SlotScope.maybeOf(context)?.reset();
      BookingScope.maybeOf(context)?.reset();

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            auth.errorMessage ?? 'Logout failed. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);

    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _selectedIndex != 0) {
          setState(() {
            _selectedIndex = 0;
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          actions: [
            if (auth != null)
              IconButton(
                tooltip: 'Logout',
                onPressed: auth.isLoading ? null : _handleLogout,
                icon: const Icon(Icons.logout_rounded),
              ),
          ],
        ),
        body: IndexedStack(
          index: _selectedIndex,
          children: widget.destinations
              .map((destination) => destination.page)
              .toList(),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: widget.destinations.map((destination) {
            return NavigationDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: destination.label,
            );
          }).toList(),
        ),
      ),
    );
  }
}
