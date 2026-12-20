import 'package:bible_app/core/database/dao/bookmark_dao.dart';
import 'package:bible_app/core/database/dao/highlight_dao.dart';

import '../../domain/models/bookmark.dart' as domain;
import '../../domain/models/favorite.dart' as domain;
import '../../domain/models/highlight.dart' as domain;

class SavedRepository {
  SavedRepository({required this._bookmarkDao, required this._highlightDao});

  final BookmarkDao _bookmarkDao;
  final HighlightDao _highlightDao;

  // ---------------------------------------------------------------------------
  // BOOKMARKS
  // ---------------------------------------------------------------------------

  Future<List<domain.Bookmark>> getBookmarks() async {
    final values = await _bookmarkDao.getAllBookmarks();

    return values.map(_mapBookmark).toList();
  }

  Stream<List<domain.Bookmark>> watchBookmarks() {
    return _bookmarkDao.watchAllBookmarks().map(
      (values) => values.map(_mapBookmark).toList(),
    );
  }

  Future<List<domain.Bookmark>> getBookmarksForVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final values = await _bookmarkDao.getBookmarksForVerse(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    return values.map(_mapBookmark).toList();
  }

  Future<void> addBookmark({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
    String? title,
  }) async {
    await _bookmarkDao.addBookmark(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
      title: title,
    );
  }

  Future<void> updateBookmarkTitle({required int id, String? title}) async {
    await _bookmarkDao.updateBookmarkTitle(id: id, title: title);
  }

  Future<void> deleteBookmark(int id) async {
    await _bookmarkDao.deleteBookmark(id);
  }

  Future<bool> isBookmarked({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final bookmarks = await getBookmarksForVerse(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    return bookmarks.isNotEmpty;
  }

  Future<bool> toggleBookmark({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
    String? title,
  }) async {
    final bookmarks = await getBookmarksForVerse(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    if (bookmarks.isNotEmpty) {
      for (final bookmark in bookmarks) {
        await _bookmarkDao.deleteBookmark(bookmark.id);
      }

      return false;
    }

    await addBookmark(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
      title: title,
    );

    return true;
  }

  Future<void> removeBookmarksForVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final bookmarks = await getBookmarksForVerse(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    for (final bookmark in bookmarks) {
      await _bookmarkDao.deleteBookmark(bookmark.id);
    }
  }

  // ---------------------------------------------------------------------------
  // FAVORITES
  // ---------------------------------------------------------------------------

  Future<List<domain.Favorite>> getFavorites() async {
    final values = await _bookmarkDao.getAllFavorites();

    return values.map(_mapFavorite).toList();
  }

  Stream<List<domain.Favorite>> watchFavorites() {
    return _bookmarkDao.watchAllFavorites().map(
      (values) => values.map(_mapFavorite).toList(),
    );
  }

  Future<bool> isFavorite({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return _bookmarkDao.isFavorite(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );
  }

  Future<bool> toggleFavorite({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final wasFavorite = await _bookmarkDao.isFavorite(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    await _bookmarkDao.toggleFavorite(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    return !wasFavorite;
  }

  Future<void> addFavorite({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    await _bookmarkDao.addFavorite(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );
  }

  Future<void> removeFavorite({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    await _bookmarkDao.removeFavorite(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );
  }

  // ---------------------------------------------------------------------------
  // HIGHLIGHTS
  // ---------------------------------------------------------------------------

  Future<List<domain.Highlight>> getHighlights() async {
    final values = await _highlightDao.getAll();

    return values.map(_mapHighlight).toList();
  }

  Stream<List<domain.Highlight>> watchHighlights() {
    return _highlightDao.watchAll().map(
      (values) => values.map(_mapHighlight).toList(),
    );
  }

  Future<List<domain.Highlight>> getHighlightsForVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final values = await _highlightDao.getForVerse(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    return values.map(_mapHighlight).toList();
  }

  Future<void> addHighlight({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
    required int startOffset,
    required int endOffset,
    required String selectedText,
    required String color,
  }) async {
    await _highlightDao.addHighlight(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
      startOffset: startOffset,
      endOffset: endOffset,
      selectedText: selectedText,
      color: color,
    );
  }

  Future<void> updateHighlightColor({
    required int id,
    required String color,
  }) async {
    await _highlightDao.updateColor(id: id, color: color);
  }

  Future<void> deleteHighlight(int id) async {
    await _highlightDao.deleteHighlight(id);
  }

  Future<void> removeHighlightsForVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    await _highlightDao.deleteForVerse(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );
  }

  // ---------------------------------------------------------------------------
  // MAPPERS
  // ---------------------------------------------------------------------------

  domain.Bookmark _mapBookmark(dynamic value) {
    return domain.Bookmark(
      id: value.id,
      versionId: value.versionId,
      bookId: value.bookId,
      chapterId: value.chapterId,
      chapterNumber: value.chapterNumber,
      verseNumber: value.verseNumber,
      title: value.title,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }

  domain.Favorite _mapFavorite(dynamic value) {
    return domain.Favorite(
      id: value.id,
      versionId: value.versionId,
      bookId: value.bookId,
      chapterId: value.chapterId,
      chapterNumber: value.chapterNumber,
      verseNumber: value.verseNumber,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }

  domain.Highlight _mapHighlight(dynamic value) {
    return domain.Highlight(
      id: value.id,
      versionId: value.versionId,
      bookId: value.bookId,
      chapterId: value.chapterId,
      chapterNumber: value.chapterNumber,
      verseNumber: value.verseNumber,
      startOffset: value.startOffset,
      endOffset: value.endOffset,
      selectedText: value.selectedText,
      color: value.color,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }
}
