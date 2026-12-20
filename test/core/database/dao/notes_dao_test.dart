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

  test('supports multiple comments on one verse', () async {
    await database.notesDao.addVerseComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      content: 'First comment',
    );

    await database.notesDao.addVerseComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      content: 'Second comment',
    );

    final comments = await database.notesDao.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(comments, hasLength(2));
  });

  test('updates and deletes a verse comment', () async {
    final id = await database.notesDao.addVerseComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      content: 'Original',
    );

    await database.notesDao.updateVerseComment(id: id, content: 'Updated');

    var comments = await database.notesDao.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(comments.first.content, 'Updated');

    await database.notesDao.deleteVerseComment(id);

    comments = await database.notesDao.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(comments, isEmpty);
  });

  test('supports chapter comments', () async {
    await database.notesDao.addChapterComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      content: 'Chapter observation',
    );

    final comments = await database.notesDao.getChapterComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
    );

    expect(comments, hasLength(1));
    expect(comments.first.content, 'Chapter observation');
  });

  test('supports general notes', () async {
    final id = await database.notesDao.addNote(
      title: 'My Note',
      content: 'Personal study note',
    );

    final notes = await database.notesDao.getAllNotes();

    expect(notes, hasLength(1));
    expect(notes.first.id, id);
    expect(notes.first.title, 'My Note');
    expect(notes.first.content, 'Personal study note');
  });

  test('supports scripture-linked notes', () async {
    await database.notesDao.addNote(
      title: 'Genesis Note',
      content: 'Creation study',
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    final notes = await database.notesDao.getNotesForReference(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(notes, hasLength(1));
    expect(notes.first.title, 'Genesis Note');
  });

  test('updates and deletes a general note', () async {
    final id = await database.notesDao.addNote(
      title: 'Old',
      content: 'Old content',
    );

    await database.notesDao.updateNote(
      id: id,
      title: 'New',
      content: 'New content',
    );

    var notes = await database.notesDao.getAllNotes();

    expect(notes.first.title, 'New');
    expect(notes.first.content, 'New content');

    await database.notesDao.deleteNote(id);

    notes = await database.notesDao.getAllNotes();

    expect(notes, isEmpty);
  });
}
