import 'package:get_it/get_it.dart';

import 'core/database/app_database.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/backup/data/backup_repository.dart';
import 'features/catalog/data/catalog_repository.dart';
import 'features/dashboard/data/dashboard_repository.dart';
import 'features/history/data/history_repository.dart';
import 'features/kitchen/data/kitchen_repository.dart';
import 'features/payment/data/payment_repository.dart';
import 'features/pos/data/order_repository.dart';
import 'features/printer/data/printer_service.dart';
import 'features/report/data/report_repository.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/shift/data/shift_repository.dart';
import 'shared/services/session_service.dart';
import 'shared/services/sync_queue_service.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final db = AppDatabase();
  getIt.registerSingleton<AppDatabase>(db);

  getIt.registerLazySingleton(() => SessionService());
  getIt.registerLazySingleton(() => SyncQueueService(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => AuthRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => ShiftRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => CatalogRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => DashboardRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => OrderRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => PaymentRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => HistoryRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => ReportRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => KitchenRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => BackupRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => SettingsRepository(getIt<AppDatabase>()));
  getIt.registerLazySingleton(() => PrinterService());
}
