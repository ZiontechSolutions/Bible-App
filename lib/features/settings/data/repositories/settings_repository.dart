import 'package:bible_app/core/database/dao/settings_dao.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/models/app_setting.dart';

class SettingsRepository {
  SettingsRepository(this._dao);

  final SettingsDao _dao;

  Future<AppSetting?> getByKey(String key) async {
    final setting = await _dao.getByKey(key);

    if (setting == null) {
      return null;
    }

    return _map(setting);
  }

  Stream<AppSetting?> watchByKey(String key) {
    return _dao
        .watchByKey(key)
        .map((setting) => setting == null ? null : _map(setting));
  }

  Future<List<AppSetting>> getAll() async {
    final settings = await _dao.getAll();
    return settings.map(_map).toList();
  }

  Stream<List<AppSetting>> watchAll() {
    return _dao.watchAll().map((settings) => settings.map(_map).toList());
  }

  Future<void> setValue({
    required String key,
    required String value,
    required String valueType,
  }) async {
    await _dao.setValue(key: key, value: value, valueType: valueType);
  }

  Future<void> delete(String key) async {
    await _dao.deleteByKey(key);
  }

  Future<void> clear() async {
    await _dao.clear();
  }

  AppSetting _map(Setting value) {
    return AppSetting(
      id: value.id,
      key: value.key,
      value: value.value,
      valueType: value.valueType,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }
}
