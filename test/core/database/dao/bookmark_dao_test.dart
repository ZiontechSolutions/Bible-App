import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('adds and retrieves a bookmark', () async {
    final id = await database.bookmarkDao.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      title: 'Creation',
    );

    final bookmarks = await database.bookmarkDao.getAllBookmarks();

    expect(bookmarks, hasLength(1));
    expect(bookmarks.first.id, id);
    expect(bookmarks.first.versionId, 1);
    expect(bookmarks.first.bookId, 1);
    expect(bookmarks.first.chapterNumber, 1);
    expect(bookmarks.first.verseNumber, 1);
    expect(bookmarks.first.title, 'Creation');
  });

  test('retrieves bookmarks for a verse', () async {
    await database.bookmarkDao.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    await database.bookmarkDao.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 2,
    );

    final results = await database.bookmarkDao.getBookmarksForVerse(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(results, hasLength(1));
    expect(results.first.verseNumber, 1);
  });

  test('updates bookmark title', () async {
    final id = await database.bookmarkDao.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      title: 'Old title',
    );

    await database.bookmarkDao.updateBookmarkTitle(id: id, title: 'New title');

    final bookmarks = await database.bookmarkDao.getAllBookmarks();

    expect(bookmarks.first.title, 'New title');
  });

  test('deletes a bookmark', () async {
    final id = await database.bookmarkDao.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    await database.bookmarkDao.deleteBookmark(id);

    final bookmarks = await database.bookmarkDao.getAllBookmarks();

    expect(bookmarks, isEmpty);
  });

  test('adds and detects a favorite', () async {
    await database.bookmarkDao.addFavorite(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    final isFavorite = await database.bookmarkDao.isFavorite(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(isFavorite, isTrue);
  });

  test('toggles a favorite on and off', () async {
    const versionId = 1;
    const bookId = 1;
    const chapterId = 1;
    const chapterNumber = 1;
    const verseNumber = 1;

    await database.bookmarkDao.toggleFavorite(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    expect(
      await database.bookmarkDao.isFavorite(
        versionId: versionId,
        bookId: bookId,
        chapterNumber: chapterNumber,
        verseNumber: verseNumber,
      ),
      isTrue,
    );

    await database.bookmarkDao.toggleFavorite(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    expect(
      await database.bookmarkDao.isFavorite(
        versionId: versionId,
        bookId: bookId,
        chapterNumber: chapterNumber,
        verseNumber: verseNumber,
      ),
      isFalse,
    );
  });

  test('removes a favorite', () async {
    await database.bookmarkDao.addFavorite(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    await database.bookmarkDao.removeFavorite(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(
      await database.bookmarkDao.isFavorite(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 1,
      ),
      isFalse,
    );
  });
}
