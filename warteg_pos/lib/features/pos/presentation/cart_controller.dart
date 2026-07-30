import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../data/order_repository.dart';

class CartState {
  CartState({
    this.items = const [],
    this.discount = 0,
    this.applyTax = true,
    this.taxRate = AppConstants.taxRate,
    this.orderMode = OrderModes.takeAway,
    this.tableId,
    this.tableName,
    this.customerName,
    this.customerPhone,
    this.customerAddress,
    this.note,
    this.heldOrderId,
  });

  final List<CartItem> items;
  final int discount;
  final bool applyTax;
  final double taxRate;
  final String orderMode;
  final int? tableId;
  final String? tableName;
  final String? customerName;
  final String? customerPhone;
  final String? customerAddress;
  final String? note;
  final int? heldOrderId;

  int get subtotal => items.fold(0, (s, i) => s + i.lineTotal);
  int get tax => applyTax ? ((subtotal - discount.clamp(0, subtotal)) * taxRate).round() : 0;
  int get total => (subtotal - discount.clamp(0, subtotal)) + tax;

  CartState copyWith({
    List<CartItem>? items,
    int? discount,
    bool? applyTax,
    double? taxRate,
    String? orderMode,
    int? tableId,
    String? tableName,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    String? note,
    int? heldOrderId,
    bool clearTable = false,
    bool clearHeld = false,
  }) {
    return CartState(
      items: items ?? this.items,
      discount: discount ?? this.discount,
      applyTax: applyTax ?? this.applyTax,
      taxRate: taxRate ?? this.taxRate,
      orderMode: orderMode ?? this.orderMode,
      tableId: clearTable ? null : (tableId ?? this.tableId),
      tableName: clearTable ? null : (tableName ?? this.tableName),
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerAddress: customerAddress ?? this.customerAddress,
      note: note ?? this.note,
      heldOrderId: clearHeld ? null : (heldOrderId ?? this.heldOrderId),
    );
  }
}

class CartNotifier extends ChangeNotifier {
  CartState _state = CartState();
  bool _defaultApplyTax = true;
  double _defaultTaxRate = AppConstants.taxRate;

  CartState get state => _state;

  void loadTaxSettings({required bool enabled, required double rate}) {
    _defaultApplyTax = enabled;
    _defaultTaxRate = rate;
    _state = _state.copyWith(applyTax: enabled, taxRate: rate);
    notifyListeners();
  }

  int productQtyInCart(int productId) {
    return _state.items
        .where((i) => i.productId == productId)
        .fold(0, (sum, i) => sum + i.qty);
  }

  void clear() {
    _state = CartState(applyTax: _defaultApplyTax, taxRate: _defaultTaxRate);
    notifyListeners();
  }

  void setMode(String mode) {
    _state = _state.copyWith(orderMode: mode, clearTable: mode != OrderModes.dineIn);
    notifyListeners();
  }

  void setTable(int id, String name) {
    _state = _state.copyWith(orderMode: OrderModes.dineIn, tableId: id, tableName: name);
    notifyListeners();
  }

  void setDelivery({String? name, String? phone, String? address}) {
    _state = _state.copyWith(
      orderMode: OrderModes.delivery,
      customerName: name,
      customerPhone: phone,
      customerAddress: address,
      clearTable: true,
    );
    notifyListeners();
  }

  void setDiscount(int value) {
    _state = _state.copyWith(discount: value);
    notifyListeners();
  }

  void setApplyTax(bool value) {
    _state = _state.copyWith(applyTax: value);
    notifyListeners();
  }

  void addProduct({
    required int productId,
    required String name,
    required int price,
    List<CartModifier> modifiers = const [],
    String? note,
  }) {
    final items = [..._state.items];
    final idx = items.indexWhere((i) =>
        i.productId == productId &&
        i.note == note &&
        listEquals(
          i.modifiers.map((m) => '${m.name}:${m.price}').toList(),
          modifiers.map((m) => '${m.name}:${m.price}').toList(),
        ));
    if (idx >= 0) {
      items[idx] = items[idx].copyWith(qty: items[idx].qty + 1);
    } else {
      items.add(CartItem(
        productId: productId,
        name: name,
        price: price,
        qty: 1,
        note: note,
        modifiers: modifiers,
      ));
    }
    _state = _state.copyWith(items: items);
    notifyListeners();
  }

  void updateQty(int index, int qty) {
    final items = [..._state.items];
    if (qty <= 0) {
      items.removeAt(index);
    } else {
      items[index] = items[index].copyWith(qty: qty);
    }
    _state = _state.copyWith(items: items);
    notifyListeners();
  }

  void setNote(int index, String note) {
    final items = [..._state.items];
    items[index] = items[index].copyWith(note: note);
    _state = _state.copyWith(items: items);
    notifyListeners();
  }

  void setSplitGroup(int index, int group) {
    final items = [..._state.items];
    items[index] = items[index].copyWith(splitGroup: group);
    _state = _state.copyWith(items: items);
    notifyListeners();
  }

  void loadHeld({
    required int orderId,
    required List<CartItem> items,
    required String orderMode,
    int? tableId,
    String? tableName,
    int discount = 0,
  }) {
    _state = CartState(
      items: items,
      orderMode: orderMode,
      tableId: tableId,
      tableName: tableName,
      discount: discount,
      applyTax: _defaultApplyTax,
      taxRate: _defaultTaxRate,
      heldOrderId: orderId,
    );
    notifyListeners();
  }
}
