import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../constants/app_constants.dart';
import '../utils/pin_hasher.dart';
import 'tables/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Users,
  Shifts,
  Categories,
  Products,
  ProductModifiers,
  RestaurantTables,
  Customers,
  Orders,
  OrderItems,
  Payments,
  AppSettings,
  AuditLogs,
  SyncQueue,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seed();
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'warteg_pos');
  }

  Future<void> seed() async {
    final userCount = await select(users).get();
    if (userCount.isNotEmpty) return;

    await into(users).insert(UsersCompanion.insert(
      name: 'SIGIT',
      pinHash: hashPin(AppConstants.defaultOwnerPin),
      role: const Value(UserRoles.owner),
    ));
    await into(users).insert(UsersCompanion.insert(
      name: 'Kasir 1',
      pinHash: hashPin('1111'),
      role: const Value(UserRoles.kasir),
    ));
    await into(users).insert(UsersCompanion.insert(
      name: 'Supervisor',
      pinHash: hashPin(AppConstants.defaultSupervisorPin),
      role: const Value(UserRoles.supervisor),
    ));

    final catMakanan = await into(categories).insert(
      CategoriesCompanion.insert(name: 'Makanan', sortOrder: const Value(1)),
    );
    final catMinuman = await into(categories).insert(
      CategoriesCompanion.insert(name: 'Minuman', sortOrder: const Value(2)),
    );
    final catSnack = await into(categories).insert(
      CategoriesCompanion.insert(name: 'Snack', sortOrder: const Value(3)),
    );

    final productsSeed = <ProductsCompanion>[
      ProductsCompanion.insert(
        name: 'Nasi Ayam',
        price: 18000,
        categoryId: Value(catMakanan),
        stock: const Value(100),
        barcode: const Value('8991001001001'),
      ),
      ProductsCompanion.insert(
        name: 'Nasi Goreng',
        price: 15000,
        categoryId: Value(catMakanan),
        stock: const Value(100),
        barcode: const Value('8991001001002'),
      ),
      ProductsCompanion.insert(
        name: 'Soto Ayam',
        price: 14000,
        categoryId: Value(catMakanan),
        stock: const Value(80),
        barcode: const Value('8991001001003'),
      ),
      ProductsCompanion.insert(
        name: 'Bakso',
        price: 16000,
        categoryId: Value(catMakanan),
        stock: const Value(90),
        barcode: const Value('8991001001004'),
      ),
      ProductsCompanion.insert(
        name: 'Mie Ayam',
        price: 13000,
        categoryId: Value(catMakanan),
        stock: const Value(90),
        barcode: const Value('8991001001005'),
      ),
      ProductsCompanion.insert(
        name: 'Es Teh',
        price: 5000,
        categoryId: Value(catMinuman),
        stock: const Value(200),
        barcode: const Value('8991002002001'),
      ),
      ProductsCompanion.insert(
        name: 'Es Jeruk',
        price: 6000,
        categoryId: Value(catMinuman),
        stock: const Value(150),
        barcode: const Value('8991002002002'),
      ),
      ProductsCompanion.insert(
        name: 'Kopi Tubruk',
        price: 7000,
        categoryId: Value(catMinuman),
        stock: const Value(100),
        barcode: const Value('8991002002003'),
      ),
      ProductsCompanion.insert(
        name: 'Kerupuk',
        price: 3000,
        categoryId: Value(catSnack),
        stock: const Value(200),
        barcode: const Value('8991003003001'),
      ),
      ProductsCompanion.insert(
        name: 'Tempe Goreng',
        price: 4000,
        categoryId: Value(catSnack),
        stock: const Value(120),
        barcode: const Value('8991003003002'),
      ),
    ];

    int? baksoId;
    for (final item in productsSeed) {
      final id = await into(products).insert(item);
      if (item.name.present && item.name.value == 'Bakso') {
        baksoId = id;
      }
    }
    final baksoProductId = baksoId;
    if (baksoProductId != null) {
      await batch((b) {
        b.insertAll(productModifiers, [
          ProductModifiersCompanion.insert(productId: baksoProductId, name: '+ Bakso', price: const Value(3000)),
          ProductModifiersCompanion.insert(productId: baksoProductId, name: '+ Telur', price: const Value(4000)),
          ProductModifiersCompanion.insert(productId: baksoProductId, name: '+ Keju', price: const Value(5000)),
          ProductModifiersCompanion.insert(productId: baksoProductId, name: '+ Sambal', price: const Value(0)),
        ]);
      });
    }

    for (var i = 1; i <= 12; i++) {
      await into(restaurantTables).insert(RestaurantTablesCompanion.insert(
        name: 'Meja $i',
        floor: Value(i <= 6 ? 'Lantai 1' : 'Lantai 2'),
      ));
    }

    await into(appSettings).insert(AppSettingsCompanion.insert(
      key: 'tax_enabled',
      value: 'true',
    ));
    await into(appSettings).insert(AppSettingsCompanion.insert(
      key: 'tax_rate',
      value: AppConstants.taxRate.toString(),
    ));
    await into(appSettings).insert(AppSettingsCompanion.insert(
      key: 'store_name',
      value: AppConstants.storeName,
    ));
  }

  Future<String> exportDbPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, 'warteg_pos.sqlite');
  }

  Future<File?> findDbFile() async {
    final path = await exportDbPath();
    final file = File(path);
    if (await file.exists()) return file;
    return null;
  }
}
