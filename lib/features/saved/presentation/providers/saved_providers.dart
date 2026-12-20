import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/models/bookmark.dart';
import '../../domain/models/favorite.dart';
import '../../domain/models/highlight.dart';

final bibleVerseBookmarkProvider = FutureProvider.autoDispose
    .family<Bookmark?, BibleSpecificVerseReference>((ref, reference) async {
      final repository = ref.watch(savedRepositoryProvider);

      final bookmarks = await repository.getBookmarksForVerse(
        versionId: reference.versionId,
        bookId: reference.bookId,
        chapterNumber: reference.chapterNumber,
        verseNumber: reference.verseNumber,
      );

      if (bookmarks.isEmpty) {
        return null;
      }

      return bookmarks.first;
    });

final bibleVerseFavoriteProvider = FutureProvider.autoDispose
    .family<bool, BibleSpecificVerseReference>((ref, reference) async {
      final repository = ref.watch(savedRepositoryProvider);

      return repository.isFavorite(
        versionId: reference.versionId,
        bookId: reference.bookId,
        chapterNumber: reference.chapterNumber,
        verseNumber: reference.verseNumber,
      );
    });

final bibleVerseHighlightsProvider = FutureProvider.autoDispose
    .family<List<Highlight>, BibleSpecificVerseReference>((
      ref,
      reference,
    ) async {
      final repository = ref.watch(savedRepositoryProvider);

      return repository.getHighlightsForVerse(
        versionId: reference.versionId,
        bookId: reference.bookId,
        chapterNumber: reference.chapterNumber,
        verseNumber: reference.verseNumber,
      );
    });

final bookmarksProvider = StreamProvider.autoDispose<List<Bookmark>>((ref) {
  final repository = ref.watch(savedRepositoryProvider);

  return repository.watchBookmarks();
});

final favoritesProvider = StreamProvider.autoDispose<List<Favorite>>((ref) {
  final repository = ref.watch(savedRepositoryProvider);

  return repository.watchFavorites();
});

final highlightsProvider = StreamProvider.autoDispose<List<Highlight>>((ref) {
  final repository = ref.watch(savedRepositoryProvider);

  return repository.watchHighlights();
});

void refreshBibleVerseSavedState(
  Ref ref,
  BibleSpecificVerseReference reference,
) {
  ref.invalidate(bibleVerseBookmarkProvider(reference));

  ref.invalidate(bibleVerseFavoriteProvider(reference));

  ref.invalidate(bibleVerseHighlightsProvider(reference));

  ref.invalidate(bookmarksProvider);
  ref.invalidate(favoritesProvider);
  ref.invalidate(highlightsProvider);
}
