import 'package:bible_app/features/bible/presentation/providers/bible_reader_target.dart';
import 'package:bible_app/features/bible/presentation/providers/bible_reader_target_provider.dart';
import 'package:bible_app/features/saved/presentation/providers/saved_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/models/highlight.dart';
import '../providers/highlight_management_provider.dart';
import '../widgets/highlight_color_sheet.dart';

class HighlightsScreen extends ConsumerWidget {
  const HighlightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highlightsAsync = ref.watch(allHighlightsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Highlights')),
      body: highlightsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorView(
          onRetry: () {
            ref.invalidate(allHighlightsProvider);
          },
        ),
        data: (highlights) {
          if (highlights.isEmpty) {
            return const _EmptyHighlightsView();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(allHighlightsProvider);
              await ref.read(allHighlightsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              itemCount: highlights.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _HighlightCard(highlight: highlights[index]);
              },
            ),
          );
        },
      ),
    );
  }
}

class _HighlightCard extends ConsumerWidget {
  const _HighlightCard({required this.highlight});

  final Highlight highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final bookAsync = ref.watch(bibleBookProvider(highlight.bookId));

    final versionAsync = ref.watch(bibleVersionsProvider);

    final bookName = bookAsync.when(
      loading: () => 'Loading...',
      error: (_, _) => 'Unknown book',
      data: (book) => book?.englishName ?? 'Unknown book',
    );

    final versionName = versionAsync.when(
      loading: () => '',
      error: (_, _) => '',
      data: (versions) {
        for (final version in versions) {
          if (version.id == highlight.versionId) {
            return version.code;
          }
        }

        return '';
      },
    );

    final color =
        HighlightColorSheet.colors[highlight.color] ??
        HighlightColorSheet.colors['yellow']!;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          _openBible(context, ref, highlight);
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(top: 5, right: 8),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '$bookName '
                      '${highlight.chapterNumber}:'
                      '${highlight.verseNumber}'
                      '${versionName.isEmpty ? '' : ' • $versionName'}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  PopupMenuButton<_HighlightMenuAction>(
                    onSelected: (action) {
                      switch (action) {
                        case _HighlightMenuAction.changeColor:
                          _changeColor(context, ref);
                          break;

                        case _HighlightMenuAction.delete:
                          _deleteHighlight(context, ref);
                          break;
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: _HighlightMenuAction.changeColor,
                        child: ListTile(
                          leading: Icon(Icons.color_lens_outlined),
                          title: Text('Change color'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: _HighlightMenuAction.delete,
                        child: ListTile(
                          leading: Icon(Icons.delete_outline),
                          title: Text('Delete'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.30),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  highlight.selectedText,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.touch_app_outlined,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Tap to open Scripture',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _changeColor(BuildContext context, WidgetRef ref) async {
    final color = await HighlightColorSheet.show(context);

    if (color == null) {
      return;
    }

    final repository = ref.read(savedRepositoryProvider);

    await repository.updateHighlightColor(id: highlight.id, color: color);

    ref.invalidate(allHighlightsProvider);

    ref.invalidate(
      bibleVerseHighlightsProvider(
        BibleSpecificVerseReference(
          versionId: highlight.versionId,
          bookId: highlight.bookId,
          chapterNumber: highlight.chapterNumber,
          verseNumber: highlight.verseNumber,
        ),
      ),
    );
  }

  Future<void> _deleteHighlight(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete highlight?'),
          content: const Text('This highlight will be permanently deleted.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    final repository = ref.read(savedRepositoryProvider);

    await repository.deleteHighlight(highlight.id);

    ref.invalidate(allHighlightsProvider);

    ref.invalidate(
      bibleVerseHighlightsProvider(
        BibleSpecificVerseReference(
          versionId: highlight.versionId,
          bookId: highlight.bookId,
          chapterNumber: highlight.chapterNumber,
          verseNumber: highlight.verseNumber,
        ),
      ),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Highlight deleted.')));
  }

  void _openBible(BuildContext context, WidgetRef ref, Highlight highlight) {
    ref
        .read(bibleReaderTargetProvider.notifier)
        .setTarget(
          BibleReaderTarget(
            versionId: highlight.versionId,
            bookId: highlight.bookId,
            chapterNumber: highlight.chapterNumber,
            verseNumber: highlight.verseNumber,
          ),
        );

    context.go('/bible');
  }
}

enum _HighlightMenuAction { changeColor, delete }

class _EmptyHighlightsView extends StatelessWidget {
  const _EmptyHighlightsView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.highlight_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              'No highlights yet',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Select words in a Bible verse '
              'and choose Highlight to save '
              'them here.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Unable to load highlights.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
