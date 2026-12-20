import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/features/notes/data/repositories/notes_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late NotesRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = NotesRepository(database.notesDao);
  });

  tearDown(() async {
    await database.close();
  });

  test('verse comment is mapped to domain model', () async {
    await repository.addVerseComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      content: 'My observation',
    );

    final results = await repository.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(results, hasLength(1));

    final result = results.first;

    expect(result.versionId, 1);
    expect(result.bookId, 1);
    expect(result.chapterId, 1);
    expect(result.chapterNumber, 1);
    expect(result.verseNumber, 1);
    expect(result.content, 'My observation');
  });

  test('chapter comment is mapped to domain model', () async {
    await repository.addChapterComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      content: 'Chapter observation',
    );

    final results = await repository.getChapterComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
    );

    expect(results, hasLength(1));

    final result = results.first;

    expect(result.versionId, 1);
    expect(result.bookId, 1);
    expect(result.chapterId, 1);
    expect(result.chapterNumber, 1);
    expect(result.content, 'Chapter observation');
  });

  test('general note is mapped to domain model', () async {
    await repository.addNote(title: 'Bible Study', content: 'Study notes');

    final results = await repository.getNotes();

    expect(results, hasLength(1));

    final result = results.first;

    expect(result.title, 'Bible Study');
    expect(result.content, 'Study notes');
  });

  test('verse comments can be retrieved by verse reference', () async {
    await repository.addVerseComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      content: 'Genesis 1:1 note',
    );

    await repository.addVerseComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 2,
      content: 'Genesis 1:2 note',
    );

    final results = await repository.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(results, hasLength(1));
    expect(results.first.content, 'Genesis 1:1 note');
  });

  test('chapter comments can be retrieved by chapter reference', () async {
    await repository.addChapterComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      content: 'Genesis chapter 1 note',
    );

    final results = await repository.getChapterComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
    );

    expect(results, hasLength(1));
    expect(results.first.content, 'Genesis chapter 1 note');
  });

  test('notes can be retrieved for a Bible reference', () async {
    await repository.addNote(
      title: 'Genesis Note',
      content: 'Reference note',
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    await repository.addNote(
      title: 'Other Note',
      content: 'Another note',
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 2,
    );

    final results = await repository.getNotesForReference(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(results, hasLength(1));
    expect(results.first.title, 'Genesis Note');
    expect(results.first.content, 'Reference note');
  });

  test('verse comment can be updated', () async {
    await repository.addVerseComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      content: 'Original comment',
    );

    final results = await repository.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    final id = results.first.id;

    await repository.updateVerseComment(id: id, content: 'Updated comment');

    final updated = await repository.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(updated, hasLength(1));
    expect(updated.first.content, 'Updated comment');
  });

  test('chapter comment can be updated', () async {
    await repository.addChapterComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      content: 'Original chapter comment',
    );

    final results = await repository.getChapterComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
    );

    final id = results.first.id;

    await repository.updateChapterComment(
      id: id,
      content: 'Updated chapter comment',
    );

    final updated = await repository.getChapterComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
    );

    expect(updated, hasLength(1));
    expect(updated.first.content, 'Updated chapter comment');
  });

  test('note can be updated', () async {
    await repository.addNote(
      title: 'Original title',
      content: 'Original content',
    );

    final results = await repository.getNotes();
    final id = results.first.id;

    await repository.updateNote(
      id: id,
      title: 'Updated title',
      content: 'Updated content',
    );

    final updated = await repository.getNotes();

    expect(updated, hasLength(1));
    expect(updated.first.title, 'Updated title');
    expect(updated.first.content, 'Updated content');
  });

  test('verse comment can be deleted', () async {
    await repository.addVerseComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
      content: 'Temporary comment',
    );

    final results = await repository.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    final id = results.first.id;

    await repository.deleteVerseComment(id);

    final remaining = await repository.getVerseComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    expect(remaining, isEmpty);
  });

  test('chapter comment can be deleted', () async {
    await repository.addChapterComment(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      content: 'Temporary comment',
    );

    final results = await repository.getChapterComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
    );

    final id = results.first.id;

    await repository.deleteChapterComment(id);

    final remaining = await repository.getChapterComments(
      versionId: 1,
      bookId: 1,
      chapterNumber: 1,
    );

    expect(remaining, isEmpty);
  });

  test('note can be deleted', () async {
    await repository.addNote(title: 'Temporary', content: 'Delete me');

    final results = await repository.getNotes();
    final id = results.first.id;

    await repository.deleteNote(id);

    expect(await repository.getNotes(), isEmpty);
  });
}
