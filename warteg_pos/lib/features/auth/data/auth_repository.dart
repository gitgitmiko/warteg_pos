import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/pin_hasher.dart';
import '../../../core/constants/app_constants.dart';

class AuthRepository {
  AuthRepository(this._db);

  final AppDatabase _db;

  Future<List<User>> activeUsers() {
    return (_db.select(_db.users)..where((u) => u.active.equals(true))).get();
  }

  Future<User?> loginWithPin(String pin) async {
    final users = await activeUsers();
    for (final u in users) {
      if (verifyPin(pin, u.pinHash)) return u;
    }
    return null;
  }

  Future<bool> verifySupervisorPin(String pin) async {
    final users = await (_db.select(_db.users)
          ..where((u) =>
              u.active.equals(true) &
              (u.role.equals(UserRoles.supervisor) |
                  u.role.equals(UserRoles.owner) |
                  u.role.equals(UserRoles.admin))))
        .get();
    return users.any((u) => verifyPin(pin, u.pinHash));
  }

  Future<void> writeAudit({
    required int? userId,
    required String? userName,
    required String action,
    String? detail,
  }) async {
    await _db.into(_db.auditLogs).insert(AuditLogsCompanion.insert(
          userId: Value(userId),
          userName: Value(userName),
          action: action,
          detail: Value(detail),
        ));
  }
}
