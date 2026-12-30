import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import 'donors_screen.dart';
import 'eligibility_calculator_screen.dart';
import 'home_screen.dart';
import 'hospitals_screen.dart';
import 'notifications_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  int _unreadCount = 0;
  int _refreshTick = 0;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
  }

  Future<void> _refreshUnread() async {
    final count = await DatabaseHelper.instance.getUnreadNotificationCount();
    if (!mounted) return;
    setState(() => _unreadCount = count);
  }

  void _onDataChanged() {
    _refreshUnread();
    setState(() => _refreshTick++);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(key: ValueKey('home_$_refreshTick'), onDataChanged: _onDataChanged),
      DonorsScreen(key: ValueKey('donors_$_refreshTick'), onDataChanged: _onDataChanged),
      const EligibilityCalculatorScreen(),
      NotificationsScreen(
        key: ValueKey('notif_$_refreshTick'),
        onDataChanged: _onDataChanged,
      ),
      HospitalsScreen(key: ValueKey('hosp_$_refreshTick')),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() => _currentIndex = idx);
          _refreshUnread();
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.emergency_outlined),
            selectedIcon: Icon(Icons.emergency),
            label: 'الطوارئ',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'المتبرعون',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'الحاسبة',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _unreadCount > 0,
              label: Text('$_unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _unreadCount > 0,
              label: Text('$_unreadCount'),
              child: const Icon(Icons.notifications),
            ),
            label: 'الإشعارات',
          ),
          const NavigationDestination(
            icon: Icon(Icons.local_hospital_outlined),
            selectedIcon: Icon(Icons.local_hospital),
            label: 'المشافي',
          ),
        ],
      ),
    );
  }
}
