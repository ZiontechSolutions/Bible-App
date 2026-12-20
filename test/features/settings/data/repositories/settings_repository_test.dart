import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/features/settings/data/repositories/settings_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late SettingsRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = SettingsRepository(database.settingsDao);
  });

  tearDown(() async {
    await database.close();
  });

  test('getByKey returns null when setting does not exist', () async {
    final result = await repository.getByKey('theme');

    expect(result, isNull);
  });

  test('setValue stores and getByKey returns a setting', () async {
    await repository.setValue(key: 'theme', value: 'dark', valueType: 'string');

    final result = await repository.getByKey('theme');

    expect(result, isNotNull);
    expect(result!.key, 'theme');
    expect(result.value, 'dark');
    expect(result.valueType, 'string');
  });

  test('setValue updates an existing setting', () async {
    await repository.setValue(
      key: 'theme',
      value: 'light',
      valueType: 'string',
    );

    await repository.setValue(key: 'theme', value: 'dark', valueType: 'string');

    final result = await repository.getByKey('theme');

    expect(result!.value, 'dark');

    final all = await repository.getAll();
    expect(all.where((setting) => setting.key == 'theme'), hasLength(1));
  });

  test('delete removes a setting', () async {
    await repository.setValue(key: 'theme', value: 'dark', valueType: 'string');

    await repository.delete('theme');

    expect(await repository.getByKey('theme'), isNull);
  });

  test('clear removes all settings', () async {
    await repository.setValue(key: 'theme', value: 'dark', valueType: 'string');

    await repository.setValue(key: 'font_size', value: '18', valueType: 'int');

    await repository.clear();

    expect(await repository.getAll(), isEmpty);
  });
}
