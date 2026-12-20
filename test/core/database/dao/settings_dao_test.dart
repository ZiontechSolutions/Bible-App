import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('inserts and retrieves a setting', () async {
    await database.settingsDao.setValue(
      key: 'theme',
      value: 'dark',
      valueType: 'string',
    );

    final setting = await database.settingsDao.getByKey('theme');

    expect(setting, isNotNull);
    expect(setting!.key, 'theme');
    expect(setting.value, 'dark');
    expect(setting.valueType, 'string');
  });

  test('updates an existing setting', () async {
    await database.settingsDao.setValue(
      key: 'font_size',
      value: '18',
      valueType: 'integer',
    );

    await database.settingsDao.setValue(
      key: 'font_size',
      value: '20',
      valueType: 'integer',
    );

    final setting = await database.settingsDao.getByKey('font_size');

    expect(setting, isNotNull);
    expect(setting!.value, '20');
  });

  test('deletes a setting by key', () async {
    await database.settingsDao.setValue(
      key: 'test_setting',
      value: 'value',
      valueType: 'string',
    );

    await database.settingsDao.deleteByKey('test_setting');

    final setting = await database.settingsDao.getByKey('test_setting');

    expect(setting, isNull);
  });

  test('returns all settings', () async {
    await database.settingsDao.setValue(
      key: 'theme',
      value: 'dark',
      valueType: 'string',
    );

    await database.settingsDao.setValue(
      key: 'font_size',
      value: '18',
      valueType: 'integer',
    );

    final settings = await database.settingsDao.getAll();

    expect(settings, hasLength(2));
  });
}
