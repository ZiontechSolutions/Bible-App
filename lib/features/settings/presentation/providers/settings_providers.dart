import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';

/// Default values for the application settings.
abstract final class AppSettingDefaults {
  static const themeMode = 'system';
  static const scriptureFontFamily = 'Roboto';
  static const scriptureFontSize = 18.0;
  static const showVerseNumbers = true;
  static const autorotate = true;
  static const narrationSpeed = 1.0;
}

/// Reads and writes persistent settings through the existing Drift database.
final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsNotifier, Map<String, String>>(
      AppSettingsNotifier.new,
    );

class AppSettingsNotifier extends AsyncNotifier<Map<String, String>> {
  @override
  Future<Map<String, String>> build() async {
    final repository = ref.watch(settingsRepositoryProvider);
    final storedSettings = await repository.getAll();

    final values = <String, String>{
      'theme_mode': AppSettingDefaults.themeMode,
      'scripture_font_family': AppSettingDefaults.scriptureFontFamily,
      'scripture_font_size': AppSettingDefaults.scriptureFontSize.toString(),
      'show_verse_numbers': AppSettingDefaults.showVerseNumbers.toString(),
      'autorotate': AppSettingDefaults.autorotate.toString(),
      'narration_speed': AppSettingDefaults.narrationSpeed.toString(),
    };

    for (final setting in storedSettings) {
      values[setting.key] = setting.value;
    }

    return values;
  }

  Future<void> setValue({
    required String key,
    required String value,
    String valueType = 'string',
  }) async {
    final repository = ref.read(settingsRepositoryProvider);

    // Persist first so a failed write does not falsely update the UI.
    await repository.setValue(key: key, value: value, valueType: valueType);

    // Riverpod 3: use the supported AsyncValue.value getter.
    final current = state.value ?? <String, String>{};

    state = AsyncData({...current, key: value});
  }

  Future<void> setBool(String key, bool value) {
    return setValue(key: key, value: value.toString(), valueType: 'bool');
  }

  Future<void> setDouble(String key, double value) {
    return setValue(key: key, value: value.toString(), valueType: 'double');
  }

  Future<void> setString(String key, String value) {
    return setValue(key: key, value: value, valueType: 'string');
  }
}

/// Resolves the saved theme preference into Flutter's ThemeMode.
final appThemeModeProvider = Provider<ThemeMode>((ref) {
  final settings = ref.watch(appSettingsProvider).value;

  switch (settings?['theme_mode'] ?? AppSettingDefaults.themeMode) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
});

/// Convenience provider for Scripture font size.
final scriptureFontSizeProvider = Provider<double>((ref) {
  final settings = ref.watch(appSettingsProvider).value;

  return double.tryParse(
        settings?['scripture_font_size'] ??
            AppSettingDefaults.scriptureFontSize.toString(),
      ) ??
      AppSettingDefaults.scriptureFontSize;
});

/// Convenience provider for Scripture font family.
final scriptureFontFamilyProvider = Provider<String>((ref) {
  final settings = ref.watch(appSettingsProvider).value;

  return settings?['scripture_font_family'] ??
      AppSettingDefaults.scriptureFontFamily;
});

/// Convenience provider for verse-number visibility.
final showVerseNumbersProvider = Provider<bool>((ref) {
  final settings = ref.watch(appSettingsProvider).value;

  return settings?['show_verse_numbers'] != 'false';
});

/// Convenience provider for reader autorotation preference.
final autorotateProvider = Provider<bool>((ref) {
  final settings = ref.watch(appSettingsProvider).value;

  return settings?['autorotate'] != 'false';
});
