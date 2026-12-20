import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/presentation/providers/settings_providers.dart';
import 'routing/app_router.dart';
import 'scrolling/app_scroll_behavior.dart';
import 'theme/app_theme.dart';

class BibleApp extends ConsumerWidget {
  const BibleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);
    final highContrast = ref.watch(
      appSettingsProvider.select(
        (settings) => settings.value?['high_contrast'] == 'true',
      ),
    );

    return MaterialApp.router(
      title: 'Bible Study',
      scrollBehavior: const AppScrollBehavior(),
      debugShowCheckedModeBanner: false,
      theme: highContrast
          ? ThemeData(
              colorScheme: const ColorScheme.highContrastLight(),
              useMaterial3: true,
            )
          : AppTheme.light,
      darkTheme: highContrast
          ? ThemeData(
              colorScheme: const ColorScheme.highContrastDark(),
              useMaterial3: true,
            )
          : AppTheme.dark,
      highContrastTheme: ThemeData(
        colorScheme: const ColorScheme.highContrastLight(),
        useMaterial3: true,
      ),
      highContrastDarkTheme: ThemeData(
        colorScheme: const ColorScheme.highContrastDark(),
        useMaterial3: true,
      ),
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
