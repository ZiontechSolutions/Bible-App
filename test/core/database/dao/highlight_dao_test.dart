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

  test('adds and retrieves a highlight', () async {
    final id = await database.highlightDao.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 0,
      endOffset: 13,
      selectedText: 'In the beginning',
      color: '#FFF59D',
    );

    final highlights = await database.highlightDao.getForVerse(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(highlights, hasLength(1));
    expect(highlights.first.id, id);
    expect(highlights.first.selectedText, 'In the beginning');
    expect(highlights.first.startOffset, 0);
    expect(highlights.first.endOffset, 13);
  });

  test('updates highlight color', () async {
    final id = await database.highlightDao.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 0,
      endOffset: 5,
      selectedText: 'In the',
      color: '#FFF59D',
    );

    await database.highlightDao.updateColor(id: id, color: '#FFCC80');

    final highlights = await database.highlightDao.getForVerse(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(highlights.first.color, '#FFCC80');
  });

  test('deletes a highlight', () async {
    final id = await database.highlightDao.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 0,
      endOffset: 5,
      selectedText: 'In the',
      color: '#FFF59D',
    );

    await database.highlightDao.deleteHighlight(id);

    final highlights = await database.highlightDao.getAll();

    expect(highlights, isEmpty);
  });

  test('deletes all highlights for a verse', () async {
    await database.highlightDao.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 0,
      endOffset: 5,
      selectedText: 'In the',
      color: '#FFF59D',
    );

    await database.highlightDao.addHighlight(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      startOffset: 6,
      endOffset: 16,
      selectedText: 'beginning',
      color: '#FFCC80',
    );

    await database.highlightDao.deleteForVerse(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    final highlights = await database.highlightDao.getAll();

    expect(highlights, isEmpty);
  });
}
