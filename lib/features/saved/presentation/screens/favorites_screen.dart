import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../bible/presentation/providers/bible_reader_target.dart';
import '../../../bible/presentation/providers/bible_reader_target_provider.dart';
import '../providers/saved_providers.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: favoritesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 42),
                const SizedBox(height: 12),
                const Text('Unable to load favorites.'),
                const SizedBox(height: 8),
                Text(error.toString(), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(favoritesProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (favorites) {
          if (favorites.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite_border, size: 56),
                    SizedBox(height: 16),
                    Text(
                      'No favorite verses yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Mark Bible verses as favorites and they '
                      'will appear here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(favoritesProvider);
              await ref.read(favoritesProvider.future);
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: favorites.length,
              itemBuilder: (context, index) {
                final favorite = favorites[index];

                final bookAsync = ref.watch(bibleBookProvider(favorite.bookId));

                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.favorite)),
                    title: bookAsync.when(
                      loading: () => Text('Book ${favorite.bookId}'),
                      error: (_, _) => Text('Book ${favorite.bookId}'),
                      data: (book) => Text(
                        '${book?.englishName ?? 'Unknown book'} '
                        '${favorite.chapterNumber}:'
                        '${favorite.verseNumber}',
                      ),
                    ),
                    subtitle: Text('Version ID: ${favorite.versionId}'),
                    onTap: () {
                      ref
                          .read(bibleReaderTargetProvider.notifier)
                          .setTarget(
                            BibleReaderTarget(
                              versionId: favorite.versionId,
                              bookId: favorite.bookId,
                              chapterNumber: favorite.chapterNumber,
                              verseNumber: favorite.verseNumber,
                            ),
                          );

                      context.go('/bible');
                    },
                    trailing: IconButton(
                      tooltip: 'Remove favorite',
                      icon: const Icon(Icons.favorite),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Remove favorite?'),
                            content: const Text(
                              'This verse will be removed from '
                              'your favorites.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, true),
                                child: const Text('Remove'),
                              ),
                            ],
                          ),
                        );

                        if (confirmed != true || !context.mounted) {
                          return;
                        }

                        await ref
                            .read(savedRepositoryProvider)
                            .removeFavorite(
                              versionId: favorite.versionId,
                              bookId: favorite.bookId,
                              chapterNumber: favorite.chapterNumber,
                              verseNumber: favorite.verseNumber,
                            );

                        ref.invalidate(favoritesProvider);
                      },
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
