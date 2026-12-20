import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/shell/app_shell.dart';

import '../../../core/database/bible_database/bible_database_service.dart';
import '../../bible/presentation/providers/bible_reader_target.dart';
import '../../bible/presentation/providers/bible_reader_target_provider.dart';
import '../data/daily_scripture_service.dart';

final dailyScriptureProvider = FutureProvider<DailyScripture?>((ref) {
  return DailyScriptureService(BibleDatabaseService.instance.database)
      .forDate(DateTime.now());
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scripture = ref.watch(dailyScriptureProvider);
    final now = DateTime.now();
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 400 ? 20.0 : 28.0;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    16,
                    horizontalPadding,
                    28,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HomeHeader(
                              date: _formatDate(now),
                              onSearch: () => context.go('/search'),
                            ),
                            const SizedBox(height: 28),
                            scripture.when(
                              loading: () => const _DailyVerseLoading(),
                              error: (error, stackTrace) => _DailyVerseMessage(
                                message: 'The daily verse could not be opened. Please try again.',
                                onRetry: () =>
                                    ref.invalidate(dailyScriptureProvider),
                              ),
                              data: (verse) {
                                if (verse == null) {
                                  return const _DailyVerseMessage(
                                    message: 'No daily verse is available in the installed Bible.',
                                  );
                                }

                                return _DailyVerseCard(
                                  verse: verse,
                                  onRead: () => _openVerse(context, ref, verse),
                                  onShare: () => _shareVerse(context, verse),
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            Center(
                              child: TextButton.icon(
                                onPressed: () => context.go('/bible'),
                                icon: const Icon(Icons.menu_book_outlined),
                                label: const Text('Open Bible'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }

  static void _openVerse(
    BuildContext context,
    WidgetRef ref,
    DailyScripture verse,
  ) {
    ref
        .read(bibleReaderTargetProvider.notifier)
        .setTarget(
          BibleReaderTarget(
            versionId: verse.kjvVersionId,
            bookId: verse.bookId,
            chapterNumber: verse.chapterNumber,
            verseNumber: verse.startVerseNumber,
          ),
        );

    context.go('/bible');
  }

  static Future<void> _shareVerse(
    BuildContext context,
    DailyScripture verse,
  ) async {
    final reference = verse.reference;
    final text = StringBuffer()
      ..writeln('$reference · KJV')
      ..writeln(verse.kjvText);

    if (verse.swahiliText != null && verse.swahiliText!.isNotEmpty) {
      text
        ..writeln()
        ..writeln('$reference · SWA')
        ..writeln(verse.swahiliText);
    }

    await SharePlus.instance.share(
      ShareParams(text: text.toString().trim(), subject: reference),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.date, required this.onSearch});

  final String date;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        IconButton(
          onPressed: AppShell.openDrawer,
          tooltip: 'Open menu',
          icon: const Icon(Icons.menu_rounded),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A moment in the Word',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                date,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onSearch,
          tooltip: 'Search Scripture',
          icon: const Icon(Icons.search_rounded),
        ),
      ],
    );
  }
}

class _DailyVerseCard extends StatelessWidget {
  const _DailyVerseCard({
    required this.verse,
    required this.onRead,
    required this.onShare,
  });

  final DailyScripture verse;
  final VoidCallback onRead;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.wb_sunny_outlined, color: colors.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "TODAY'S PASSAGE",
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  verse.theme,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            verse.reference,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: onRead,
            borderRadius: BorderRadius.circular(8),
            child: Text(
              verse.kjvText,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFamily: 'serif',
                height: 1.5,
                fontWeight: FontWeight.w400,
                letterSpacing: .05,
              ),
            ),
          ),
          if (verse.swahiliText != null && verse.swahiliText!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: colors.outlineVariant.withValues(alpha: .7)),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'SWAHILI',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .9,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              verse.swahiliText!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: 'serif',
                height: 1.55,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onRead,
                  icon: const Icon(Icons.menu_book_rounded, size: 18),
                  label: const Text('Read in context'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                onPressed: onShare,
                tooltip: 'Share daily verse',
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyVerseLoading extends StatelessWidget {
  const _DailyVerseLoading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 260,
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _DailyVerseMessage extends StatelessWidget {
  const _DailyVerseMessage({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.menu_book_outlined, color: colors.primary, size: 28),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ],
      ),
    );
  }
}
