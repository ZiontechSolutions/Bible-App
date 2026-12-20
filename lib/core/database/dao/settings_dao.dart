import 'package:bible_app/core/database/tables/settings_tables.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [Settings])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Future<Setting?> getByKey(String key) {
    return (select(
      settings,
    )..where((tbl) => tbl.key.equals(key))).getSingleOrNull();
  }

  Stream<Setting?> watchByKey(String key) {
    return (select(
      settings,
    )..where((tbl) => tbl.key.equals(key))).watchSingleOrNull();
  }

  Future<List<Setting>> getAll() {
    return (select(
      settings,
    )..orderBy([(tbl) => OrderingTerm(expression: tbl.key)])).get();
  }

  Stream<List<Setting>> watchAll() {
    return (select(
      settings,
    )..orderBy([(tbl) => OrderingTerm(expression: tbl.key)])).watch();
  }

  Future<int> setValue({
    required String key,
    required String value,
    required String valueType,
  }) async {
    final existing = await getByKey(key);

    if (existing == null) {
      return into(settings).insert(
        SettingsCompanion.insert(key: key, value: value, valueType: valueType),
      );
    }

    return (update(settings)..where((tbl) => tbl.id.equals(existing.id))).write(
      SettingsCompanion(
        value: Value(value),
        valueType: Value(valueType),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> deleteByKey(String key) {
    return (delete(settings)..where((tbl) => tbl.key.equals(key))).go();
  }

  Future<int> clear() {
    return delete(settings).go();
  }
}
