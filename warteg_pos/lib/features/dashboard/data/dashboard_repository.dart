import 'package:drift/drift.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';

class DashboardStats {
  DashboardStats({
    required this.salesToday,
    required this.transactionsToday,
    required this.itemsSoldToday,
  });

  final int salesToday;
  final int transactionsToday;
  final int itemsSoldToday;
}

class DashboardRepository {
  DashboardRepository(this._db);

  final AppDatabase _db;

  Future<DashboardStats> todayStats() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));

    final orders = await (_db.select(_db.orders)
          ..where((o) =>
              o.status.equals(OrderStatus.paid) &
              o.paidAt.isBiggerOrEqualValue(start) &
              o.paidAt.isSmallerThanValue(end)))
        .get();

    var sales = 0;
    for (final o in orders) {
      sales += o.total;
    }

    var items = 0;
    if (orders.isNotEmpty) {
      final ids = orders.map((o) => o.id).toList();
      final orderItems = await (_db.select(_db.orderItems)..where((i) => i.orderId.isIn(ids))).get();
      for (final i in orderItems) {
        items += i.qty;
      }
    }

    return DashboardStats(
      salesToday: sales,
      transactionsToday: orders.length,
      itemsSoldToday: items,
    );
  }
}
