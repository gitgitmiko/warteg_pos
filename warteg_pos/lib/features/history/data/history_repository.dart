import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

class HistoryRepository {
  HistoryRepository(this._db);

  final AppDatabase _db;

  Future<List<Order>> listOrders({DateTime? from, DateTime? to, String? status}) {
    final q = _db.select(_db.orders);
    if (status != null) q.where((o) => o.status.equals(status));
    if (from != null) q.where((o) => o.createdAt.isBiggerOrEqualValue(from));
    if (to != null) q.where((o) => o.createdAt.isSmallerThanValue(to));
    q.orderBy([(o) => OrderingTerm.desc(o.createdAt)]);
    return q.get();
  }

  Future<List<OrderItem>> items(int orderId) {
    return (_db.select(_db.orderItems)..where((i) => i.orderId.equals(orderId))).get();
  }

  Future<Payment?> paymentOf(int orderId) {
    return (_db.select(_db.payments)..where((p) => p.orderId.equals(orderId))).getSingleOrNull();
  }
}
