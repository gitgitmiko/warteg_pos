import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/backup/data/backup_repository.dart';
import '../features/catalog/data/catalog_repository.dart';
import '../features/dashboard/data/dashboard_repository.dart';
import '../features/history/data/history_repository.dart';
import '../features/kitchen/data/kitchen_repository.dart';
import '../features/payment/data/payment_repository.dart';
import '../features/pos/data/order_repository.dart';
import '../features/printer/data/printer_service.dart';
import '../features/report/data/report_repository.dart';
import '../features/settings/data/settings_repository.dart';
import '../features/shift/data/shift_repository.dart';
import '../injection.dart';
import 'services/session_service.dart';
import 'services/sync_queue_service.dart';

final sessionProvider = ChangeNotifierProvider<SessionService>((ref) => getIt<SessionService>());

final authRepoProvider = Provider((ref) => getIt<AuthRepository>());
final shiftRepoProvider = Provider((ref) => getIt<ShiftRepository>());
final catalogRepoProvider = Provider((ref) => getIt<CatalogRepository>());
final dashboardRepoProvider = Provider((ref) => getIt<DashboardRepository>());
final orderRepoProvider = Provider((ref) => getIt<OrderRepository>());
final paymentRepoProvider = Provider((ref) => getIt<PaymentRepository>());
final historyRepoProvider = Provider((ref) => getIt<HistoryRepository>());
final reportRepoProvider = Provider((ref) => getIt<ReportRepository>());
final kitchenRepoProvider = Provider((ref) => getIt<KitchenRepository>());
final backupRepoProvider = Provider((ref) => getIt<BackupRepository>());
final settingsRepoProvider = Provider((ref) => getIt<SettingsRepository>());
final printerServiceProvider = Provider((ref) => getIt<PrinterService>());
final syncQueueProvider = Provider((ref) => getIt<SyncQueueService>());
final dbProvider = Provider((ref) => getIt<AppDatabase>());

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(catalogRepoProvider).watchCategories();
});

final productsProvider = StreamProvider.family<List<Product>, ({int? categoryId, String query})>((ref, args) {
  return ref.watch(catalogRepoProvider).watchProducts(categoryId: args.categoryId, query: args.query);
});

final tablesProvider = StreamProvider<List<RestaurantTable>>((ref) {
  return ref.watch(catalogRepoProvider).watchTables();
});

final kitchenOrdersProvider = StreamProvider<List<Order>>((ref) {
  return ref.watch(kitchenRepoProvider).watchKitchenOrders();
});

final dashboardStatsProvider = FutureProvider<DashboardStats>((ref) {
  return ref.watch(dashboardRepoProvider).todayStats();
});

final taxSettingsProvider = FutureProvider<TaxSettings>((ref) {
  return ref.watch(settingsRepoProvider).taxSettings();
});
