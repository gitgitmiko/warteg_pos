import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/responsive.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.child});

  final Widget child;

  int _index(String location) {
    if (location.startsWith('/home/catalog')) return 1;
    if (location.startsWith('/home/history')) return 2;
    if (location.startsWith('/home/kitchen')) return 3;
    if (location.startsWith('/home/report')) return 4;
    if (location.startsWith('/home/settings') ||
        location.startsWith('/home/printer') ||
        location.startsWith('/home/backup')) {
      return 5;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final selected = _index(location);
    final wide = context.isExpandedLayout;
    final screenW = MediaQuery.sizeOf(context).width;

    final destinations = const [
      NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Produk'),
      NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Riwayat'),
      NavigationDestination(icon: Icon(Icons.soup_kitchen_outlined), selectedIcon: Icon(Icons.soup_kitchen), label: 'Dapur'),
      NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Laporan'),
      NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Lainnya'),
    ];

    void go(int i) {
      switch (i) {
        case 0:
          context.go('/home/dashboard');
        case 1:
          context.go('/home/catalog');
        case 2:
          context.go('/home/history');
        case 3:
          context.go('/home/kitchen');
        case 4:
          context.go('/home/report');
        case 5:
          context.go('/home/settings');
      }
    }

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: selected,
              onDestinationSelected: go,
              extended: screenW >= 1100,
              labelType: screenW >= 1100
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Home')),
                NavigationRailDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: Text('Produk')),
                NavigationRailDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: Text('Riwayat')),
                NavigationRailDestination(icon: Icon(Icons.soup_kitchen_outlined), selectedIcon: Icon(Icons.soup_kitchen), label: Text('Dapur')),
                NavigationRailDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: Text('Laporan')),
                NavigationRailDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: Text('Lainnya')),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/pos'),
          icon: const Icon(Icons.point_of_sale),
          label: const Text('Kasir'),
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        destinations: destinations,
        onDestinationSelected: go,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        height: 72,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/pos'),
        icon: const Icon(Icons.point_of_sale),
        label: const Text('Kasir'),
        heroTag: 'home-kasir-fab',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endDocked,
    );
  }
}
