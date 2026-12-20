import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/features/saved/data/repositories/saved_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late SavedRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());

    repository = SavedRepository(
      bookmarkDao: database.bookmarkDao,
      highlightDao: database.highlightDao,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('bookmark is mapped to domain model', () async {
    await repository.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      title: 'Creation',
    );

    final results = await repository.getBookmarks();

    expect(results, hasLength(1));

    final result = results.first;

    expect(result.versionId, 1);
    expect(result.bookId, 1);
    expect(result.chapterId, 1);
    expect(result.chapterNumber, 1);
    expect(result.verseNumber, 1);
    expect(result.title, 'Creation');
  });

  test('bookmarks can be retrieved for a verse', () async {
    await repository.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      title: 'Genesis 1:1',
    );

    await repository.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 2,
      title: 'Genesis 1:2',
    );

    final results = await repository.getBookmarksForVerse(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(results, hasLength(1));
    expect(results.first.title, 'Genesis 1:1');
  });

  test('bookmark title can be updated', () async {
    await repository.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      title: 'Original',
    );

    final results = await repository.getBookmarks();
    final id = results.first.id;

    await repository.updateBookmarkTitle(id: id, title: 'Updated');

    final updated = await repository.getBookmarks();

    expect(updated, hasLength(1));
    expect(updated.first.title, 'Updated');
  });

  test('bookmark can be deleted', () async {
    await repository.addBookmark(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    final results = await repository.getBookmarks();
    final id = results.first.id;

    await repository.deleteBookmark(id);

    expect(await repository.getBookmarks(), isEmpty);
  });

  test('favorite can be toggled on', () async {
    await repository.toggleFavorite(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(
      await repository.isFavorite(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 1,
      ),
      isTrue,
    );
  });

  test('favorite can be toggled off', () async {
    await repository.toggleFavorite(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    await repository.toggleFavorite(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(
      await repository.isFavorite(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 1,
      ),
      isFalse,
    );
  });

  test('favorites are mapped to domain models', () async {
    await repository.toggleFavorite(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    final results = await repository.getFavorites();

    expect(results, hasLength(1));
    expect(results.first.versionId, 1);
    expect(results.first.bookId, 1);
    expect(results.first.chapterNumber, 1);
    expect(results.first.verseNumber, 1);
  });

  test('highlight is mapped to domain model', () async {
    await repository.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 0,
      endOffset: 15,
      selectedText: 'In the beginning',
      color: 'yellow',
    );

    final results = await repository.getHighlights();

    expect(results, hasLength(1));

    final result = results.first;

    expect(result.versionId, 1);
    expect(result.bookId, 1);
    expect(result.chapterId, 1);
    expect(result.chapterNumber, 1);
    expect(result.verseNumber, 1);
    expect(result.startOffset, 0);
    expect(result.endOffset, 15);
    expect(result.selectedText, 'In the beginning');
    expect(result.color, 'yellow');
  });

  test('highlights can be retrieved for a verse', () async {
    await repository.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 0,
      endOffset: 5,
      selectedText: 'In the',
      color: 'yellow',
    );

    await repository.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 2,
      startOffset: 0,
      endOffset: 5,
      selectedText: 'And the',
      color: 'green',
    );

    final results = await repository.getHighlightsForVerse(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(results, hasLength(1));
    expect(results.first.selectedText, 'In the');
  });

  test('highlight color can be updated', () async {
    await repository.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 0,
      endOffset: 10,
      selectedText: 'beginning',
      color: 'yellow',
    );

    final results = await repository.getHighlights();
    final id = results.first.id;

    await repository.updateHighlightColor(id: id, color: 'blue');

    final updated = await repository.getHighlights();

    expect(updated, hasLength(1));
    expect(updated.first.color, 'blue');
  });

  test('highlight can be deleted', () async {
    await repository.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 0,
      endOffset: 10,
      selectedText: 'beginning',
      color: 'yellow',
    );

    final results = await repository.getHighlights();
    final id = results.first.id;

    await repository.deleteHighlight(id);

    expect(await repository.getHighlights(), isEmpty);
  });
}
