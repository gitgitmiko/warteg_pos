import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

class ShiftRepository {
  ShiftRepository(this._db);

  final AppDatabase _db;

  Future<Shift?> currentOpenShift() {
    return (_db.select(_db.shifts)
          ..where((s) => s.isOpen.equals(true))
          ..orderBy([(s) => OrderingTerm.desc(s.openedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<Shift> openShift({
    required User cashier,
    required int modal,
  }) async {
    final existing = await currentOpenShift();
    if (existing != null) return existing;

    final id = await _db.into(_db.shifts).insert(ShiftsCompanion.insert(
          cashierId: cashier.id,
          cashierName: cashier.name,
          openedAt: DateTime.now(),
          modal: Value(modal),
        ));
    return (_db.select(_db.shifts)..where((s) => s.id.equals(id))).getSingle();
  }

  Future<Shift> closeShift(int shiftId, {required Map<String, int> totals}) async {
    await (_db.update(_db.shifts)..where((s) => s.id.equals(shiftId))).write(
      ShiftsCompanion(
        isOpen: const Value(false),
        closedAt: Value(DateTime.now()),
        cashTotal: Value(totals['cash'] ?? 0),
        qrisTotal: Value(totals['qris'] ?? 0),
        debitTotal: Value(totals['debit'] ?? 0),
        transferTotal: Value(totals['transfer'] ?? 0),
        hutangTotal: Value(totals['hutang'] ?? 0),
      ),
    );
    return (_db.select(_db.shifts)..where((s) => s.id.equals(shiftId))).getSingle();
  }

  Future<Map<String, int>> paymentTotalsForShift(int shiftId) async {
    final orders = await (_db.select(_db.orders)
          ..where((o) => o.shiftId.equals(shiftId) & o.status.equals('paid')))
        .get();
    final map = <String, int>{
      'cash': 0,
      'qris': 0,
      'debit': 0,
      'transfer': 0,
      'hutang': 0,
    };
    for (final o in orders) {
      final key = o.paymentType ?? 'cash';
      map[key] = (map[key] ?? 0) + o.total;
    }
    return map;
  }
}
