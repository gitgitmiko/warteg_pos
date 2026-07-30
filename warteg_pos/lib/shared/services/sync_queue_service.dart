import 'dart:convert';

import '../../core/database/app_database.dart';
import 'package:drift/drift.dart';

class SyncQueueService {
  SyncQueueService(this._db);

  final AppDatabase _db;

  Future<void> enqueue({
    required String entity,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
  }) async {
    await _db.into(_db.syncQueue).insert(SyncQueueCompanion.insert(
          entity: entity,
          entityId: entityId,
          operation: operation,
          payload: jsonEncode(payload),
        ));
  }

  Future<List<SyncQueueData>> pending() {
    return (_db.select(_db.syncQueue)..where((t) => t.status.equals('pending'))).get();
  }

  Future<void> markSynced(int id) async {
    await (_db.update(_db.syncQueue)..where((t) => t.id.equals(id))).write(
      SyncQueueCompanion(
        status: const Value('synced'),
        syncedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Placeholder background sync — cloud API belum dihubungkan.
  Future<int> processPendingStub() async {
    final items = await pending();
    return items.length;
  }
}
