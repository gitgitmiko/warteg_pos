import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../shared/services/sync_queue_service.dart';

class CartModifier {
  CartModifier({required this.name, required this.price});

  final String name;
  final int price;

  Map<String, dynamic> toJson() => {'name': name, 'price': price};

  factory CartModifier.fromJson(Map<String, dynamic> json) => CartModifier(
        name: json['name'] as String,
        price: json['price'] as int,
      );
}

class CartItem {
  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.qty,
    this.note,
    this.modifiers = const [],
    this.splitGroup = 0,
  });

  final int productId;
  final String name;
  final int price;
  int qty;
  String? note;
  List<CartModifier> modifiers;
  int splitGroup;

  int get modifiersTotal => modifiers.fold(0, (s, m) => s + m.price);
  int get lineTotal => (price + modifiersTotal) * qty;

  CartItem copyWith({
    int? qty,
    String? note,
    List<CartModifier>? modifiers,
    int? splitGroup,
  }) {
    return CartItem(
      productId: productId,
      name: name,
      price: price,
      qty: qty ?? this.qty,
      note: note ?? this.note,
      modifiers: modifiers ?? this.modifiers,
      splitGroup: splitGroup ?? this.splitGroup,
    );
  }
}

class CheckoutResult {
  CheckoutResult({required this.order, required this.payment});

  final Order order;
  final Payment payment;
}

class OrderRepository {
  OrderRepository(this._db);

  final AppDatabase _db;
  final _uuid = const Uuid();

  String _invoice() {
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    return 'INV-$stamp-${_uuid.v4().substring(0, 4).toUpperCase()}';
  }

  Future<CheckoutResult> checkout({
    required List<CartItem> items,
    required User cashier,
    required Shift shift,
    required String paymentType,
    required int cashReceived,
    int discount = 0,
    bool applyTax = true,
    double taxRate = AppConstants.taxRate,
    String orderMode = OrderModes.takeAway,
    int? tableId,
    String? tableName,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    String? note,
    SyncQueueService? sync,
  }) async {
    if (items.isEmpty) {
      throw StateError('Keranjang kosong');
    }

    final subtotal = items.fold<int>(0, (s, i) => s + i.lineTotal);
    final safeDiscount = discount.clamp(0, subtotal);
    final afterDiscount = subtotal - safeDiscount;
    final tax = applyTax ? (afterDiscount * taxRate).round() : 0;
    final total = afterDiscount + tax;
    final change = paymentType == PaymentTypes.cash ? (cashReceived - total).clamp(0, 1 << 31) : 0;

    if (paymentType == PaymentTypes.cash && cashReceived < total) {
      throw StateError('Uang tunai kurang');
    }

    return _db.transaction(() async {
      final orderId = await _db.into(_db.orders).insert(OrdersCompanion.insert(
            invoice: _invoice(),
            tableId: Value(tableId),
            diningTableName: Value(tableName),
            cashierId: cashier.id,
            cashierName: cashier.name,
            shiftId: Value(shift.id),
            status: const Value(OrderStatus.paid),
            orderMode: Value(orderMode),
            kitchenStatus: const Value(OrderStatus.cooking),
            customerName: Value(customerName),
            customerPhone: Value(customerPhone),
            customerAddress: Value(customerAddress),
            subtotal: Value(subtotal),
            discount: Value(safeDiscount),
            tax: Value(tax),
            total: Value(total),
            paymentType: Value(paymentType),
            note: Value(note),
            paidAt: Value(DateTime.now()),
          ));

      for (final item in items) {
        await _db.into(_db.orderItems).insert(OrderItemsCompanion.insert(
              orderId: orderId,
              productId: Value(item.productId),
              productName: item.name,
              qty: item.qty,
              price: item.price,
              note: Value(item.note),
              modifiersJson: Value(jsonEncode(item.modifiers.map((m) => m.toJson()).toList())),
              modifiersTotal: Value(item.modifiersTotal),
              subtotal: item.lineTotal,
              splitGroup: Value(item.splitGroup),
            ));

        final product = await (_db.select(_db.products)..where((p) => p.id.equals(item.productId)))
            .getSingleOrNull();
        if (product != null && product.trackStock) {
          final next = (product.stock - item.qty).clamp(0, 1 << 31);
          await (_db.update(_db.products)..where((p) => p.id.equals(item.productId)))
              .write(ProductsCompanion(stock: Value(next)));
        }
      }

      final paymentId = await _db.into(_db.payments).insert(PaymentsCompanion.insert(
            orderId: orderId,
            paymentType: paymentType,
            amount: total,
            cashReceived: Value(cashReceived),
            changeAmount: Value(change),
          ));

      if (tableId != null) {
        await (_db.update(_db.restaurantTables)..where((t) => t.id.equals(tableId)))
            .write(const RestaurantTablesCompanion(status: Value(TableStatus.empty)));
      }

      final order = await (_db.select(_db.orders)..where((o) => o.id.equals(orderId))).getSingle();
      final payment =
          await (_db.select(_db.payments)..where((p) => p.id.equals(paymentId))).getSingle();

      await sync?.enqueue(
        entity: 'orders',
        entityId: order.id.toString(),
        operation: 'create',
        payload: {
          'invoice': order.invoice,
          'total': order.total,
          'paymentType': paymentType,
        },
      );

      return CheckoutResult(order: order, payment: payment);
    });
  }

  Future<Order> holdOrder({
    required List<CartItem> items,
    required User cashier,
    required Shift shift,
    required String holdLabel,
    String orderMode = OrderModes.takeAway,
    int? tableId,
    String? tableName,
    int discount = 0,
    bool applyTax = true,
    double taxRate = AppConstants.taxRate,
  }) async {
    final subtotal = items.fold<int>(0, (s, i) => s + i.lineTotal);
    final safeDiscount = discount.clamp(0, subtotal);
    final afterDiscount = subtotal - safeDiscount;
    final tax = applyTax ? (afterDiscount * taxRate).round() : 0;
    final total = afterDiscount + tax;

    return _db.transaction(() async {
      final orderId = await _db.into(_db.orders).insert(OrdersCompanion.insert(
            invoice: _invoice(),
            tableId: Value(tableId),
            diningTableName: Value(tableName),
            cashierId: cashier.id,
            cashierName: cashier.name,
            shiftId: Value(shift.id),
            status: const Value(OrderStatus.held),
            orderMode: Value(orderMode),
            holdLabel: Value(holdLabel),
            subtotal: Value(subtotal),
            discount: Value(safeDiscount),
            tax: Value(tax),
            total: Value(total),
          ));

      for (final item in items) {
        await _db.into(_db.orderItems).insert(OrderItemsCompanion.insert(
              orderId: orderId,
              productId: Value(item.productId),
              productName: item.name,
              qty: item.qty,
              price: item.price,
              note: Value(item.note),
              modifiersJson: Value(jsonEncode(item.modifiers.map((m) => m.toJson()).toList())),
              modifiersTotal: Value(item.modifiersTotal),
              subtotal: item.lineTotal,
              splitGroup: Value(item.splitGroup),
            ));
      }

      if (tableId != null) {
        await (_db.update(_db.restaurantTables)..where((t) => t.id.equals(tableId)))
            .write(const RestaurantTablesCompanion(status: Value(TableStatus.occupied)));
      }

      return (_db.select(_db.orders)..where((o) => o.id.equals(orderId))).getSingle();
    });
  }

  Future<List<Order>> heldOrders() {
    return (_db.select(_db.orders)
          ..where((o) => o.status.equals(OrderStatus.held))
          ..orderBy([(o) => OrderingTerm.desc(o.createdAt)]))
        .get();
  }

  Future<List<OrderItem>> itemsOf(int orderId) {
    return (_db.select(_db.orderItems)..where((i) => i.orderId.equals(orderId))).get();
  }

  Future<List<CartItem>> cartFromHeld(int orderId) async {
    final items = await itemsOf(orderId);
    return items
        .map((i) {
          final mods = (jsonDecode(i.modifiersJson) as List)
              .map((e) => CartModifier.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
          return CartItem(
            productId: i.productId ?? 0,
            name: i.productName,
            price: i.price,
            qty: i.qty,
            note: i.note,
            modifiers: mods,
            splitGroup: i.splitGroup,
          );
        })
        .toList();
  }

  Future<void> cancelHeld(int orderId) async {
    final order = await (_db.select(_db.orders)..where((o) => o.id.equals(orderId))).getSingle();
    await (_db.update(_db.orders)..where((o) => o.id.equals(orderId))).write(
      const OrdersCompanion(status: Value(OrderStatus.cancelled)),
    );
    if (order.tableId != null) {
      await (_db.update(_db.restaurantTables)..where((t) => t.id.equals(order.tableId!)))
          .write(const RestaurantTablesCompanion(status: Value(TableStatus.empty)));
    }
  }

  Future<Order?> byId(int id) {
    return (_db.select(_db.orders)..where((o) => o.id.equals(id))).getSingleOrNull();
  }
}
