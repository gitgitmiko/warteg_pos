import 'package:drift/drift.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';

class TaxSettings {
  const TaxSettings({required this.enabled, required this.rate});

  final bool enabled;
  final double rate;
}

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const taxEnabledKey = 'tax_enabled';
  static const taxRateKey = 'tax_rate';

  Future<TaxSettings> taxSettings() async {
    final rows = await _db.select(_db.appSettings).get();
    final map = {for (final r in rows) r.key: r.value};
    final enabled = map[taxEnabledKey] != 'false';
    final rate = double.tryParse(map[taxRateKey] ?? '') ?? AppConstants.taxRate;
    return TaxSettings(enabled: enabled, rate: rate);
  }

  Future<bool> isTaxEnabled() async => (await taxSettings()).enabled;

  Future<double> taxRate() async => (await taxSettings()).rate;

  Future<void> setTaxEnabled(bool enabled) => _upsert(taxEnabledKey, enabled.toString());

  Future<void> setTaxRate(double rate) => _upsert(taxRateKey, rate.toString());

  Future<void> _upsert(String key, String value) async {
    final existing = await (_db.select(_db.appSettings)..where((s) => s.key.equals(key))).getSingleOrNull();
    if (existing == null) {
      await _db.into(_db.appSettings).insert(AppSettingsCompanion.insert(key: key, value: value));
    } else {
      await (_db.update(_db.appSettings)..where((s) => s.key.equals(key)))
          .write(AppSettingsCompanion(value: Value(value)));
    }
  }
}
