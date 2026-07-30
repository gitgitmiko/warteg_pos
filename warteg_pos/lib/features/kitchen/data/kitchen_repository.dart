import 'package:drift/drift.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';

class KitchenRepository {
  KitchenRepository(this._db);

  final AppDatabase _db;

  Stream<List<Order>> watchKitchenOrders() {
    return (_db.select(_db.orders)
          ..where((o) =>
              (o.kitchenStatus.equals(OrderStatus.cooking) |
                  o.kitchenStatus.equals(OrderStatus.ready)) &
              (o.status.equals(OrderStatus.paid) | o.status.equals(OrderStatus.held)))
          ..orderBy([(o) => OrderingTerm.asc(o.createdAt)]))
        .watch();
  }

  Future<void> setKitchenStatus(int orderId, String status) async {
    await (_db.update(_db.orders)..where((o) => o.id.equals(orderId))).write(
      OrdersCompanion(kitchenStatus: Value(status)),
    );
  }

  Future<List<OrderItem>> items(int orderId) {
    return (_db.select(_db.orderItems)..where((i) => i.orderId.equals(orderId))).get();
  }
}
