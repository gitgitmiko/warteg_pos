import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

class CatalogRepository {
  CatalogRepository(this._db);

  final AppDatabase _db;

  Stream<List<Category>> watchCategories() {
    return (_db.select(_db.categories)
          ..where((c) => c.active.equals(true))
          ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
        .watch();
  }

  Future<List<Category>> allCategories({bool includeInactive = false}) {
    final q = _db.select(_db.categories);
    if (!includeInactive) q.where((c) => c.active.equals(true));
    q.orderBy([(c) => OrderingTerm.asc(c.sortOrder)]);
    return q.get();
  }

  Future<int> upsertCategory({int? id, required String name, int sortOrder = 0}) {
    if (id == null) {
      return _db.into(_db.categories).insert(
            CategoriesCompanion.insert(name: name, sortOrder: Value(sortOrder)),
          );
    }
    return (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(name: Value(name), sortOrder: Value(sortOrder)),
    );
  }

  Future<void> deactivateCategory(int id) async {
    await (_db.update(_db.categories)..where((c) => c.id.equals(id)))
        .write(const CategoriesCompanion(active: Value(false)));
  }

  Stream<List<Product>> watchProducts({int? categoryId, String? query}) {
    final q = _db.select(_db.products)..where((p) => p.active.equals(true));
    if (categoryId != null) {
      q.where((p) => p.categoryId.equals(categoryId));
    }
    if (query != null && query.trim().isNotEmpty) {
      final like = '%${query.trim()}%';
      q.where((p) => p.name.like(like) | p.barcode.like(like));
    }
    q.orderBy([(p) => OrderingTerm.asc(p.name)]);
    return q.watch();
  }

  Future<List<Product>> allProducts({bool includeInactive = false}) {
    final q = _db.select(_db.products);
    if (!includeInactive) q.where((p) => p.active.equals(true));
    q.orderBy([(p) => OrderingTerm.asc(p.name)]);
    return q.get();
  }

  Future<Product?> byBarcode(String barcode) {
    return (_db.select(_db.products)
          ..where((p) => p.barcode.equals(barcode) & p.active.equals(true)))
        .getSingleOrNull();
  }

  Future<Product?> byId(int id) {
    return (_db.select(_db.products)..where((p) => p.id.equals(id))).getSingleOrNull();
  }

  Future<int> upsertProduct({
    int? id,
    required String name,
    required int price,
    int? categoryId,
    int stock = 0,
    String? barcode,
    String? photoPath,
    String unit = 'pcs',
    bool trackStock = true,
    bool active = true,
  }) {
    if (id == null) {
      return _db.into(_db.products).insert(ProductsCompanion.insert(
            name: name,
            price: price,
            categoryId: Value(categoryId),
            stock: Value(stock),
            barcode: Value(barcode),
            photoPath: Value(photoPath),
            unit: Value(unit),
            trackStock: Value(trackStock),
            active: Value(active),
          ));
    }
    return (_db.update(_db.products)..where((p) => p.id.equals(id))).write(
      ProductsCompanion(
        name: Value(name),
        price: Value(price),
        categoryId: Value(categoryId),
        stock: Value(stock),
        barcode: Value(barcode),
        photoPath: Value(photoPath),
        unit: Value(unit),
        trackStock: Value(trackStock),
        active: Value(active),
      ),
    );
  }

  Future<void> deactivateProduct(int id) async {
    await (_db.update(_db.products)..where((p) => p.id.equals(id)))
        .write(const ProductsCompanion(active: Value(false)));
  }

  Future<List<ProductModifier>> modifiersFor(int productId) {
    return (_db.select(_db.productModifiers)
          ..where((m) => m.productId.equals(productId) & m.active.equals(true)))
        .get();
  }

  Future<List<RestaurantTable>> tables({String? floor}) {
    final q = _db.select(_db.restaurantTables)..where((t) => t.active.equals(true));
    if (floor != null) q.where((t) => t.floor.equals(floor));
    q.orderBy([(t) => OrderingTerm.asc(t.name)]);
    return q.get();
  }

  Stream<List<RestaurantTable>> watchTables() {
    return (_db.select(_db.restaurantTables)
          ..where((t) => t.active.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  Future<void> setTableStatus(int tableId, String status) async {
    await (_db.update(_db.restaurantTables)..where((t) => t.id.equals(tableId)))
        .write(RestaurantTablesCompanion(status: Value(status)));
  }

  Future<int> upsertTable({
    int? id,
    required String name,
    String floor = 'Lantai 1',
    int capacity = 4,
  }) {
    if (id == null) {
      return _db.into(_db.restaurantTables).insert(
            RestaurantTablesCompanion.insert(name: name, floor: Value(floor), capacity: Value(capacity)),
          );
    }
    return (_db.update(_db.restaurantTables)..where((t) => t.id.equals(id))).write(
      RestaurantTablesCompanion(name: Value(name), floor: Value(floor), capacity: Value(capacity)),
    );
  }
}
