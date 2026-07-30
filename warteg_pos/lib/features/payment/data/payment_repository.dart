import 'package:drift/drift.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/pin_hasher.dart';

class PaymentRepository {
  PaymentRepository(this._db);

  final AppDatabase _db;

  Future<Order> refundOrder({
    required int orderId,
    required String supervisorPin,
    required User actor,
  }) async {
    final supervisors = await (_db.select(_db.users)
          ..where((u) =>
              u.active.equals(true) &
              (u.role.equals(UserRoles.supervisor) |
                  u.role.equals(UserRoles.owner) |
                  u.role.equals(UserRoles.admin))))
        .get();
    final ok = supervisors.any((u) => verifyPin(supervisorPin, u.pinHash));
    if (!ok) throw StateError('PIN Supervisor salah');

    return _db.transaction(() async {
      final order = await (_db.select(_db.orders)..where((o) => o.id.equals(orderId))).getSingle();
      if (order.status != OrderStatus.paid) {
        throw StateError('Hanya transaksi paid yang bisa di-refund');
      }

      final items = await (_db.select(_db.orderItems)..where((i) => i.orderId.equals(orderId))).get();
      for (final item in items) {
        if (item.productId == null) continue;
        final product =
            await (_db.select(_db.products)..where((p) => p.id.equals(item.productId!))).getSingleOrNull();
        if (product != null && product.trackStock) {
          await (_db.update(_db.products)..where((p) => p.id.equals(product.id)))
              .write(ProductsCompanion(stock: Value(product.stock + item.qty)));
        }
      }

      await (_db.update(_db.orders)..where((o) => o.id.equals(orderId))).write(
        OrdersCompanion(
          status: const Value(OrderStatus.refunded),
          refundedAt: Value(DateTime.now()),
          kitchenStatus: const Value(OrderStatus.cancelled),
        ),
      );

      await _db.into(_db.auditLogs).insert(AuditLogsCompanion.insert(
            userId: Value(actor.id),
            userName: Value(actor.name),
            action: 'refund',
            detail: Value('Refund ${order.invoice} total ${order.total}'),
          ));

      return (_db.select(_db.orders)..where((o) => o.id.equals(orderId))).getSingle();
    });
  }
}
