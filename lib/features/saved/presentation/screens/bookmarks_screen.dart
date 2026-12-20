import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../bible/presentation/providers/bible_reader_target.dart';
import '../../../bible/presentation/providers/bible_reader_target_provider.dart';
import '../../domain/models/bookmark.dart';
import '../providers/saved_providers.dart';

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookmarksAsync = ref.watch(bookmarksProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: bookmarksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'Unable to load bookmarks.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => ref.invalidate(bookmarksProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (bookmarks) {
          if (bookmarks.isEmpty) {
            return const _EmptyBookmarksView();
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(bookmarksProvider);
              await ref.read(bookmarksProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: bookmarks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _BookmarkCard(bookmark: bookmarks[index]);
              },
            ),
          );
        },
      ),
    );
  }
}

class _BookmarkCard extends ConsumerWidget {
  const _BookmarkCard({required this.bookmark});

  final Bookmark bookmark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final bookAsync = ref.watch(bibleBookProvider(bookmark.bookId));

    final versionsAsync = ref.watch(bibleVersionsProvider);

    final bookName = bookAsync.when(
      loading: () => 'Loading book...',
      error: (_, _) => 'Unknown book',
      data: (book) => book?.englishName ?? 'Unknown book',
    );

    final versionName = versionsAsync.when(
      loading: () => '',
      error: (_, _) => '',
      data: (versions) {
        for (final version in versions) {
          if (version.id == bookmark.versionId) {
            return version.code;
          }
        }

        return '';
      },
    );

    final reference =
        '$bookName '
        '${bookmark.chapterNumber}:${bookmark.verseNumber}';

    final hasTitle = bookmark.title?.trim().isNotEmpty == true;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(
            Icons.bookmark,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          hasTitle ? bookmark.title!.trim() : reference,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            hasTitle
                ? '$reference'
                      '${versionName.isEmpty ? '' : ' • $versionName'}'
                : versionName.isEmpty
                ? 'Saved Bible verse'
                : 'Saved Bible verse • $versionName',
          ),
        ),
        trailing: PopupMenuButton<_BookmarkAction>(
          tooltip: 'Bookmark options',
          onSelected: (action) {
            switch (action) {
              case _BookmarkAction.open:
                _openBookmark(context, ref);
              case _BookmarkAction.delete:
                _confirmDelete(context, ref);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _BookmarkAction.open,
              child: ListTile(
                leading: Icon(Icons.menu_book_outlined),
                title: Text('Open in Bible'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            PopupMenuItem(
              value: _BookmarkAction.delete,
              child: ListTile(
                leading: Icon(Icons.delete_outline),
                title: Text('Delete bookmark'),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
        onTap: () => _openBookmark(context, ref),
      ),
    );
  }

  void _openBookmark(BuildContext context, WidgetRef ref) {
    ref
        .read(bibleReaderTargetProvider.notifier)
        .setTarget(
          BibleReaderTarget(
            versionId: bookmark.versionId,
            bookId: bookmark.bookId,
            chapterNumber: bookmark.chapterNumber,
            verseNumber: bookmark.verseNumber,
          ),
        );

    context.go('/bible');
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete bookmark?'),
        content: const Text(
          'This bookmark will be removed. '
          'The Bible text will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    await ref.read(savedRepositoryProvider).deleteBookmark(bookmark.id);

    ref.invalidate(bookmarksProvider);

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Bookmark deleted.')));
  }
}

enum _BookmarkAction { open, delete }

class _EmptyBookmarksView extends StatelessWidget {
  const _EmptyBookmarksView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bookmark_border,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              'No bookmarks yet',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bookmark a Bible verse while reading, '
              'and it will appear here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
