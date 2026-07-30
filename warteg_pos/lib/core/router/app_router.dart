import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_page.dart';
import '../../features/backup/presentation/backup_page.dart';
import '../../features/catalog/presentation/catalog_page.dart';
import '../../features/dashboard/presentation/home_shell.dart';
import '../../features/history/presentation/history_page.dart';
import '../../features/kitchen/presentation/kitchen_page.dart';
import '../../features/payment/presentation/payment_page.dart';
import '../../features/pos/presentation/pos_page.dart';
import '../../features/printer/presentation/printer_page.dart';
import '../../features/report/presentation/report_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/shift/presentation/open_shift_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../injection.dart';
import '../../shared/services/session_service.dart';

final _rootKey = GlobalKey<NavigatorState>();

GoRouter createRouter() {
  final session = getIt<SessionService>();

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/login',
    refreshListenable: session,
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == '/login';
      if (!session.isLoggedIn) return loggingIn ? null : '/login';
      if (loggingIn) {
        return session.hasOpenShift ? '/home/dashboard' : '/open-shift';
      }
      if (!session.hasOpenShift && state.matchedLocation != '/open-shift') {
        return '/open-shift';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (c, s) => const LoginPage()),
      GoRoute(path: '/open-shift', builder: (c, s) => const OpenShiftPage()),
      GoRoute(path: '/pos', builder: (c, s) => const PosPage()),
      GoRoute(path: '/payment', builder: (c, s) => const PaymentPage()),
      ShellRoute(
        builder: (context, state, child) => HomeShell(child: child),
        routes: [
          GoRoute(path: '/home/dashboard', builder: (c, s) => const DashboardPage()),
          GoRoute(path: '/home/catalog', builder: (c, s) => const CatalogPage()),
          GoRoute(path: '/home/history', builder: (c, s) => const HistoryPage()),
          GoRoute(path: '/home/kitchen', builder: (c, s) => const KitchenPage()),
          GoRoute(path: '/home/report', builder: (c, s) => const ReportPage()),
          GoRoute(path: '/home/printer', builder: (c, s) => const PrinterPage()),
          GoRoute(path: '/home/backup', builder: (c, s) => const BackupPage()),
          GoRoute(path: '/home/settings', builder: (c, s) => const SettingsPage()),
        ],
      ),
    ],
  );
}

final routerProvider = Provider<GoRouter>((ref) => createRouter());
