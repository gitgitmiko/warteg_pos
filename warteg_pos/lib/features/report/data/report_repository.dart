import 'package:drift/drift.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';

class ReportSummary {
  ReportSummary({
    required this.totalSales,
    required this.transactionCount,
    required this.byPayment,
    required this.topProducts,
    required this.busyHours,
  });

  final int totalSales;
  final int transactionCount;
  final Map<String, int> byPayment;
  final List<({String name, int qty})> topProducts;
  final List<({int hour, int count})> busyHours;
}

class ReportRepository {
  ReportRepository(this._db);

  final AppDatabase _db;

  Future<ReportSummary> summary({required DateTime from, required DateTime to}) async {
    final orders = await (_db.select(_db.orders)
          ..where((o) =>
              o.status.equals(OrderStatus.paid) &
              o.paidAt.isBiggerOrEqualValue(from) &
              o.paidAt.isSmallerThanValue(to)))
        .get();

    var total = 0;
    final byPayment = <String, int>{};
    final hourCount = <int, int>{};

    for (final o in orders) {
      total += o.total;
      final pt = o.paymentType ?? 'cash';
      byPayment[pt] = (byPayment[pt] ?? 0) + o.total;
      final hour = (o.paidAt ?? o.createdAt).hour;
      hourCount[hour] = (hourCount[hour] ?? 0) + 1;
    }

    final productQty = <String, int>{};
    if (orders.isNotEmpty) {
      final ids = orders.map((o) => o.id).toList();
      final items = await (_db.select(_db.orderItems)..where((i) => i.orderId.isIn(ids))).get();
      for (final i in items) {
        productQty[i.productName] = (productQty[i.productName] ?? 0) + i.qty;
      }
    }

    final top = productQty.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final busy = hourCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ReportSummary(
      totalSales: total,
      transactionCount: orders.length,
      byPayment: byPayment,
      topProducts: top.take(10).map((e) => (name: e.key, qty: e.value)).toList(),
      busyHours: busy.take(8).map((e) => (hour: e.key, count: e.value)).toList(),
    );
  }

  Future<Map<String, int>> byCashier({required DateTime from, required DateTime to}) async {
    final orders = await (_db.select(_db.orders)
          ..where((o) =>
              o.status.equals(OrderStatus.paid) &
              o.paidAt.isBiggerOrEqualValue(from) &
              o.paidAt.isSmallerThanValue(to)))
        .get();
    final map = <String, int>{};
    for (final o in orders) {
      map[o.cashierName] = (map[o.cashierName] ?? 0) + o.total;
    }
    return map;
  }
}
