import 'package:bible_app/core/database/tables/bookmark_tables.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';

part 'bookmark_dao.g.dart';

@DriftAccessor(tables: [Bookmarks, Favorites])
class BookmarkDao extends DatabaseAccessor<AppDatabase>
    with _$BookmarkDaoMixin {
  BookmarkDao(super.db);

  // ---------------------------------------------------------------------------
  // Bookmarks
  // ---------------------------------------------------------------------------

  Future<List<Bookmark>> getAllBookmarks() {
    return (select(
      bookmarks,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])).get();
  }

  Stream<List<Bookmark>> watchAllBookmarks() {
    return (select(
      bookmarks,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])).watch();
  }

  Future<List<Bookmark>> getBookmarksForVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return (select(bookmarks)
          ..where(
            (tbl) =>
                tbl.versionId.equals(versionId) &
                tbl.bookId.equals(bookId) &
                tbl.chapterNumber.equals(chapterNumber) &
                tbl.verseNumber.equals(verseNumber),
          )
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .get();
  }

  Future<int> addBookmark({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
    String? title,
  }) {
    return into(bookmarks).insert(
      BookmarksCompanion.insert(
        versionId: versionId,
        bookId: bookId,
        chapterId: chapterId,
        chapterNumber: chapterNumber,
        verseNumber: verseNumber,
        title: Value(title),
      ),
    );
  }

  Future<int> updateBookmarkTitle({required int id, String? title}) {
    return (update(bookmarks)..where((tbl) => tbl.id.equals(id))).write(
      BookmarksCompanion(title: Value(title), updatedAt: Value(DateTime.now())),
    );
  }

  Future<int> deleteBookmark(int id) {
    return (delete(bookmarks)..where((tbl) => tbl.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Favorites
  // ---------------------------------------------------------------------------

  Future<List<Favorite>> getAllFavorites() {
    return (select(
      favorites,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])).get();
  }

  Stream<List<Favorite>> watchAllFavorites() {
    return (select(
      favorites,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])).watch();
  }

  Future<Favorite?> getFavoriteForVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return (select(favorites)..where(
          (tbl) =>
              tbl.versionId.equals(versionId) &
              tbl.bookId.equals(bookId) &
              tbl.chapterNumber.equals(chapterNumber) &
              tbl.verseNumber.equals(verseNumber),
        ))
        .getSingleOrNull();
  }

  Future<bool> isFavorite({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final favorite = await getFavoriteForVerse(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    return favorite != null;
  }

  Future<int> addFavorite({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return into(favorites).insert(
      FavoritesCompanion.insert(
        versionId: versionId,
        bookId: bookId,
        chapterId: chapterId,
        chapterNumber: chapterNumber,
        verseNumber: verseNumber,
      ),
    );
  }

  Future<int> removeFavorite({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return (delete(favorites)..where(
          (tbl) =>
              tbl.versionId.equals(versionId) &
              tbl.bookId.equals(bookId) &
              tbl.chapterNumber.equals(chapterNumber) &
              tbl.verseNumber.equals(verseNumber),
        ))
        .go();
  }

  Future<void> toggleFavorite({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final existing = await getFavoriteForVerse(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    if (existing != null) {
      await (delete(
        favorites,
      )..where((tbl) => tbl.id.equals(existing.id))).go();
      return;
    }

    await addFavorite(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );
  }
}
