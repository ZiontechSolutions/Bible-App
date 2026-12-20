import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/presentation/providers/bible_providers.dart';
import '../providers/settings_providers.dart';
import '../../../reader_tools/presentation/personal_data_controls.dart';
import '../../../reader_tools/presentation/reader_tools_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final themeMode = ref.watch(appThemeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 40),
                const SizedBox(height: 12),
                const Text('Unable to load settings.'),
                const SizedBox(height: 8),
                Text(error.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    ref.invalidate(appSettingsProvider);
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (settings) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _SettingsSection(
              title: 'Appearance',
              subtitle: 'Personalise how the app looks.',
              icon: Icons.palette_outlined,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Theme'),
                  subtitle: Text(_themeLabel(themeMode)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _selectTheme(context, ref, themeMode),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('High contrast'),
                  subtitle: const Text('Increase contrast across the app'),
                  value: settings['high_contrast'] == 'true',
                  onChanged: (value) => ref
                      .read(appSettingsProvider.notifier)
                      .setBool('high_contrast', value),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'Bible Reader',
              subtitle: 'Adjust Scripture text and reading behaviour.',
              icon: Icons.menu_book_outlined,
              children: [
                _PreferredBibleVersionSetting(settings: settings),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reading ruler'),
                  subtitle: const Text(
                    'Keep a reading band visible as you scroll',
                  ),
                  value: ref.watch(readingRulerProvider),
                  onChanged: (value) => ref
                      .read(appSettingsProvider.notifier)
                      .setBool('reading_ruler', value),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Scripture font'),
                  subtitle: Text(
                    settings['scripture_font_family'] ??
                        AppSettingDefaults.scriptureFontFamily,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _selectFont(context, ref, settings),
                ),
                const SizedBox(height: 8),
                Text(
                  'Font size',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Row(
                  children: [
                    const Icon(Icons.text_fields, size: 18),
                    Expanded(
                      child: Slider(
                        min: 14,
                        max: 32,
                        divisions: 18,
                        value: _fontSize(settings),
                        label: '${_fontSize(settings).round()}',
                        onChanged: (value) {
                          ref
                              .read(appSettingsProvider.notifier)
                              .setDouble('scripture_font_size', value);
                        },
                      ),
                    ),
                    Text('${_fontSize(settings).round()}'),
                  ],
                ),
                const SizedBox(height: 4),
                _PreviewText(
                  fontFamily:
                      settings['scripture_font_family'] ??
                      AppSettingDefaults.scriptureFontFamily,
                  fontSize: _fontSize(settings),
                ),
                const Divider(height: 28),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show verse numbers'),
                  subtitle: const Text(
                    'Display verse numbers alongside Scripture.',
                  ),
                  value: _boolSetting(
                    settings,
                    'show_verse_numbers',
                    AppSettingDefaults.showVerseNumbers,
                  ),
                  onChanged: (value) {
                    ref
                        .read(appSettingsProvider.notifier)
                        .setBool('show_verse_numbers', value);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Autorotate screen'),
                  subtitle: const Text(
                    'Allow the reader to follow device orientation.',
                  ),
                  value: _boolSetting(
                    settings,
                    'autorotate',
                    AppSettingDefaults.autorotate,
                  ),
                  onChanged: (value) {
                    ref
                        .read(appSettingsProvider.notifier)
                        .setBool('autorotate', value);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'Narration',
              subtitle: 'Configure future text-to-speech controls.',
              icon: Icons.record_voice_over_outlined,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.speed),
                  title: const Text('Narration speed'),
                  subtitle: Text(
                    '${_narrationSpeed(settings).toStringAsFixed(2)}×',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _selectNarrationSpeed(context, ref, settings),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 8),
                  child: Text(
                    'Narration playback will be connected to the '
                    'offline text-to-speech engine separately.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'Data & Storage',
              subtitle: 'Manage locally stored application data.',
              icon: Icons.storage_outlined,
              children: [
                const BackupControls(),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.offline_pin_outlined),
                  title: Text('Offline Bible'),
                  subtitle: Text(
                    'Bible text is bundled with the app and '
                    'does not require importing.',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cleaning_services_outlined),
                  title: const Text('Clear narration cache'),
                  subtitle: const Text(
                    'Available when narration caching is implemented.',
                  ),
                  enabled: false,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SettingsSection(
              title: 'About',
              subtitle: 'Application information.',
              icon: Icons.info_outline,
              children: [
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Bible (KJV & Swahili)'),
                  subtitle: Text('Offline Bible reading and study.'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Developer'),
                  subtitle: const Text('Bro. Joshua Cheruiyot'),
                  onTap: () => _showDeveloper(context),
                ),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.menu_book_outlined),
                  title: Text('Bible content'),
                  subtitle: Text('King James Version and Swahili Bible.'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static bool _boolSetting(
    Map<String, String> settings,
    String key,
    bool fallback,
  ) {
    final value = settings[key];

    if (value == null) return fallback;

    return value == 'true';
  }

  static double _fontSize(Map<String, String> settings) {
    final value = double.tryParse(settings['scripture_font_size'] ?? '');

    if (value == null) return AppSettingDefaults.scriptureFontSize;

    return value.clamp(14.0, 32.0);
  }

  static double _narrationSpeed(Map<String, String> settings) {
    final value = double.tryParse(settings['narration_speed'] ?? '');

    if (value == null) return AppSettingDefaults.narrationSpeed;

    return value.clamp(0.5, 2.0);
  }

  static String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'Follow device settings';
    }
  }

  Future<void> _selectTheme(
    BuildContext context,
    WidgetRef ref,
    ThemeMode currentMode,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Choose theme',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            _ChoiceTile(
              title: 'System default',
              subtitle: 'Follow the device theme',
              value: 'system',
              selected: currentMode == ThemeMode.system,
            ),
            _ChoiceTile(
              title: 'Light',
              value: 'light',
              selected: currentMode == ThemeMode.light,
            ),
            _ChoiceTile(
              title: 'Dark',
              value: 'dark',
              selected: currentMode == ThemeMode.dark,
            ),
          ],
        ),
      ),
    );

    if (selected == null) return;

    await ref
        .read(appSettingsProvider.notifier)
        .setString('theme_mode', selected);
  }

  Future<void> _selectFont(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> settings,
  ) async {
    const fonts = [
      'Roboto',
      'Montserrat',
      'Poppins',
      'Open Sans',
      'Lato',
      'Merriweather',
    ];

    final current =
        settings['scripture_font_family'] ??
        AppSettingDefaults.scriptureFontFamily;

    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text(
                'Scripture font',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            for (final font in fonts)
              ListTile(
                title: Text(font),
                subtitle: Text(
                  'The Lord is my shepherd.',
                  style: TextStyle(fontFamily: font),
                ),
                trailing: current == font
                    ? const Icon(Icons.check_circle)
                    : null,
                onTap: () => Navigator.pop(context, font),
              ),
          ],
        ),
      ),
    );

    if (selected == null) return;

    await ref
        .read(appSettingsProvider.notifier)
        .setString('scripture_font_family', selected);
  }

  Future<void> _selectNarrationSpeed(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> settings,
  ) async {
    final selected = await showModalBottomSheet<double>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Narration speed',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            for (final speed in [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0])
              ListTile(
                title: Text('${speed.toStringAsFixed(2)}×'),
                trailing: _narrationSpeed(settings) == speed
                    ? const Icon(Icons.check_circle)
                    : null,
                onTap: () => Navigator.pop(context, speed),
              ),
          ],
        ),
      ),
    );

    if (selected == null) return;

    await ref
        .read(appSettingsProvider.notifier)
        .setDouble('narration_speed', selected);
  }

  void _showDeveloper(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Bible (KJV & Swahili)',
      applicationVersion: '1.0.0',
      applicationLegalese:
          'Developed by Bro. Joshua Cheruiyot\n'
          'Email: jokiche07@gmail.com\n'
          'Phone: +254 726 674 946',
    );
  }
}

class _PreferredBibleVersionSetting extends ConsumerWidget {
  const _PreferredBibleVersionSetting({required this.settings});

  final Map<String, String> settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionsAsync = ref.watch(bibleVersionsProvider);
    final storedId = int.tryParse(settings['preferred_bible_version_id'] ?? '');

    return versionsAsync.when(
      loading: () => const ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.translate),
        title: Text('Preferred Bible version'),
        subtitle: Text('Loading available versions…'),
      ),
      error: (error, stackTrace) => const ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.error_outline),
        title: Text('Preferred Bible version'),
        subtitle: Text('Unable to load Bible versions.'),
      ),
      data: (versions) {
        if (versions.isEmpty) {
          return const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.translate),
            title: Text('Preferred Bible version'),
            subtitle: Text('No Bible versions are available.'),
          );
        }

        final selectedId = versions.any((version) => version.id == storedId)
            ? storedId
            : versions.first.id;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.translate),
              title: Text('Preferred Bible version'),
              subtitle: Text(
                'Used when the Bible reader opens. You can still change it while reading.',
              ),
            ),
            DropdownButtonFormField<int>(
              initialValue: selectedId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Bible version',
                border: OutlineInputBorder(),
              ),
              items: versions
                  .map(
                    (version) => DropdownMenuItem<int>(
                      value: version.id,
                      child: Text(
                        '${version.code} — ${version.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (versionId) {
                if (versionId == null) return;
                ref
                    .read(appSettingsProvider.notifier)
                    .setString(
                      'preferred_bible_version_id',
                      versionId.toString(),
                    );
              },
            ),
          ],
        );
      },
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.children,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(subtitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _PreviewText extends StatelessWidget {
  const _PreviewText({required this.fontFamily, required this.fontSize});

  final String fontFamily;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'The Lord is my shepherd; I shall not want.',
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSize,
          height: 1.6,
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.value,
    required this.selected,
    this.subtitle,
  });

  final String title;
  final String value;
  final String? subtitle;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: selected ? const Icon(Icons.check_circle) : null,
      onTap: () => Navigator.pop(context, value),
    );
  }
}
