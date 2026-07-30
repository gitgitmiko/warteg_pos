import 'package:drift/drift.dart';

class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get pinHash => text()();
  TextColumn get role => text().withDefault(const Constant('kasir'))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Shifts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cashierId => integer().references(Users, #id)();
  TextColumn get cashierName => text()();
  DateTimeColumn get openedAt => dateTime()();
  DateTimeColumn get closedAt => dateTime().nullable()();
  IntColumn get modal => integer().withDefault(const Constant(0))();
  IntColumn get cashTotal => integer().withDefault(const Constant(0))();
  IntColumn get qrisTotal => integer().withDefault(const Constant(0))();
  IntColumn get debitTotal => integer().withDefault(const Constant(0))();
  IntColumn get transferTotal => integer().withDefault(const Constant(0))();
  IntColumn get hutangTotal => integer().withDefault(const Constant(0))();
  BoolColumn get isOpen => boolean().withDefault(const Constant(true))();
}

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  IntColumn get price => integer()();
  TextColumn get barcode => text().nullable()();
  IntColumn get categoryId => integer().references(Categories, #id).nullable()();
  IntColumn get stock => integer().withDefault(const Constant(0))();
  TextColumn get photoPath => text().nullable()();
  TextColumn get unit => text().withDefault(const Constant('pcs'))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  BoolColumn get trackStock => boolean().withDefault(const Constant(true))();
}

class ProductModifiers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get name => text()();
  IntColumn get price => integer().withDefault(const Constant(0))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

class RestaurantTables extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get floor => text().withDefault(const Constant('Lantai 1'))();
  TextColumn get status => text().withDefault(const Constant('empty'))();
  IntColumn get capacity => integer().withDefault(const Constant(4))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  IntColumn get point => integer().withDefault(const Constant(0))();
}

class Orders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoice => text().unique()();
  IntColumn get tableId => integer().nullable()();
  TextColumn get diningTableName => text().nullable()();
  IntColumn get cashierId => integer()();
  TextColumn get cashierName => text()();
  IntColumn get shiftId => integer().nullable()();
  TextColumn get status => text().withDefault(const Constant('draft'))();
  TextColumn get orderMode => text().withDefault(const Constant('take_away'))();
  TextColumn get kitchenStatus => text().nullable()();
  TextColumn get holdLabel => text().nullable()();
  TextColumn get customerName => text().nullable()();
  TextColumn get customerPhone => text().nullable()();
  TextColumn get customerAddress => text().nullable()();
  IntColumn get subtotal => integer().withDefault(const Constant(0))();
  IntColumn get discount => integer().withDefault(const Constant(0))();
  IntColumn get tax => integer().withDefault(const Constant(0))();
  IntColumn get total => integer().withDefault(const Constant(0))();
  TextColumn get paymentType => text().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get paidAt => dateTime().nullable()();
  DateTimeColumn get refundedAt => dateTime().nullable()();
}

class OrderItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().references(Orders, #id)();
  IntColumn get productId => integer().nullable()();
  TextColumn get productName => text()();
  IntColumn get qty => integer()();
  IntColumn get price => integer()();
  TextColumn get note => text().nullable()();
  TextColumn get modifiersJson => text().withDefault(const Constant('[]'))();
  IntColumn get modifiersTotal => integer().withDefault(const Constant(0))();
  IntColumn get subtotal => integer()();
  IntColumn get splitGroup => integer().withDefault(const Constant(0))();
}

class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().references(Orders, #id)();
  TextColumn get paymentType => text()();
  IntColumn get amount => integer()();
  IntColumn get cashReceived => integer().withDefault(const Constant(0))();
  IntColumn get changeAmount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class AppSettings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get key => text().unique()();
  TextColumn get value => text()();
}

class AuditLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId => integer().nullable()();
  TextColumn get userName => text().nullable()();
  TextColumn get action => text()();
  TextColumn get detail => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entity => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  TextColumn get payload => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();
}
