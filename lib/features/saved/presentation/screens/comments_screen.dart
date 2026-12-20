import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../notes/domain/models/chapter_comment.dart';
import '../../../notes/domain/models/verse_comment.dart';

final savedVerseCommentsProvider =
    StreamProvider.autoDispose<List<VerseComment>>((ref) async* {
      final repository = ref.watch(notesRepositoryProvider);

      await for (final comments in repository.watchAllVerseComments()) {
        yield comments
            .map(
              (comment) => VerseComment(
                id: comment.id,
                versionId: comment.versionId,
                bookId: comment.bookId,
                chapterId: comment.chapterId,
                chapterNumber: comment.chapterNumber,
                verseNumber: comment.verseNumber,
                content: comment.content,
                createdAt: comment.createdAt,
                updatedAt: comment.updatedAt,
              ),
            )
            .toList();
      }
    });

final savedChapterCommentsProvider =
    StreamProvider.autoDispose<List<ChapterComment>>((ref) async* {
      final repository = ref.watch(notesRepositoryProvider);

      await for (final comments in repository.watchAllChapterComments()) {
        yield comments
            .map(
              (comment) => ChapterComment(
                id: comment.id,
                versionId: comment.versionId,
                bookId: comment.bookId,
                chapterId: comment.chapterId,
                chapterNumber: comment.chapterNumber,
                content: comment.content,
                createdAt: comment.createdAt,
                updatedAt: comment.updatedAt,
              ),
            )
            .toList();
      }
    });

class CommentsScreen extends ConsumerWidget {
  const CommentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verseCommentsAsync = ref.watch(savedVerseCommentsProvider);
    final chapterCommentsAsync = ref.watch(savedChapterCommentsProvider);

    // Use the domain models returned by NotesRepository.
    // asData?.value is compatible with Riverpod versions that do not
    // provide the valueOrNull getter.
    final verseComments = verseCommentsAsync.asData?.value ?? <VerseComment>[];

    final chapterComments =
        chapterCommentsAsync.asData?.value ?? <ChapterComment>[];

    final isLoading =
        verseCommentsAsync.isLoading || chapterCommentsAsync.isLoading;

    final hasError =
        verseCommentsAsync.hasError || chapterCommentsAsync.hasError;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Comments'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.format_quote), text: 'Verse comments'),
              Tab(
                icon: Icon(Icons.menu_book_outlined),
                text: 'Chapter comments',
              ),
            ],
          ),
        ),
        body: Builder(
          builder: (context) {
            if (isLoading && verseComments.isEmpty && chapterComments.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (hasError && verseComments.isEmpty && chapterComments.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 42),
                      const SizedBox(height: 12),
                      const Text('Unable to load comments.'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          ref.invalidate(savedVerseCommentsProvider);
                          ref.invalidate(savedChapterCommentsProvider);
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return TabBarView(
              children: [
                _VerseCommentsList(comments: verseComments),
                _ChapterCommentsList(comments: chapterComments),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _VerseCommentsList extends ConsumerWidget {
  const _VerseCommentsList({required this.comments});

  final List<VerseComment> comments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (comments.isEmpty) {
      return const _EmptyComments(message: 'No verse comments saved.');
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(savedVerseCommentsProvider);
        await ref.read(savedVerseCommentsProvider.future);
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: comments.length,
        itemBuilder: (context, index) {
          final comment = comments[index];

          return _CommentCard(
            key: ValueKey('verse-${comment.id}'),
            bookId: comment.bookId,
            chapterNumber: comment.chapterNumber,
            verseNumber: comment.verseNumber,
            content: comment.content,
            updatedAt: comment.updatedAt,
            onDelete: () async {
              await ref
                  .read(notesRepositoryProvider)
                  .deleteVerseComment(comment.id);

              ref.invalidate(savedVerseCommentsProvider);
            },
          );
        },
      ),
    );
  }
}

class _ChapterCommentsList extends ConsumerWidget {
  const _ChapterCommentsList({required this.comments});

  final List<ChapterComment> comments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (comments.isEmpty) {
      return const _EmptyComments(message: 'No chapter comments saved.');
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(savedChapterCommentsProvider);
        await ref.read(savedChapterCommentsProvider.future);
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: comments.length,
        itemBuilder: (context, index) {
          final comment = comments[index];

          return _CommentCard(
            key: ValueKey('chapter-${comment.id}'),
            bookId: comment.bookId,
            chapterNumber: comment.chapterNumber,
            content: comment.content,
            updatedAt: comment.updatedAt,
            onDelete: () async {
              await ref
                  .read(notesRepositoryProvider)
                  .deleteChapterComment(comment.id);

              ref.invalidate(savedChapterCommentsProvider);
            },
          );
        },
      ),
    );
  }
}

class _CommentCard extends ConsumerWidget {
  const _CommentCard({
    super.key,
    required this.bookId,
    required this.chapterNumber,
    required this.content,
    required this.updatedAt,
    required this.onDelete,
    this.verseNumber,
  });

  final int bookId;
  final int chapterNumber;
  final int? verseNumber;
  final String content;
  final DateTime updatedAt;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookAsync = ref.watch(bibleBookProvider(bookId));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.comment_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: bookAsync.when(
                    loading: () => const Text('Loading Bible reference...'),
                    error: (error, stackTrace) =>
                        const Text('Bible reference unavailable'),
                    data: (book) {
                      final bookName = book?.englishName ?? 'Unknown book';

                      final reference = verseNumber == null
                          ? '$bookName $chapterNumber'
                          : '$bookName $chapterNumber:$verseNumber';

                      return Text(
                        reference,
                        style: Theme.of(context).textTheme.titleMedium,
                      );
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Delete comment',
                  onPressed: () => _confirmDelete(context),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(content),
            const SizedBox(height: 8),
            Text(
              'Updated ${_formatDate(updatedAt)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete comment?'),
        content: const Text('This comment will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await onDelete();

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Comment deleted.')));
    } catch (error) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to delete comment: $error')),
      );
    }
  }
}

class _EmptyComments extends StatelessWidget {
  const _EmptyComments({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.comment_outlined, size: 56),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) {
  final local = date.toLocal();

  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');

  return '$day/$month/${local.year}';
}
