import 'package:bible_app/core/database/app_database.dart' as domain;

import '../../../../core/database/app_database.dart';
import '../../../../core/database/dao/notes_dao.dart';

class NotesRepository {
  NotesRepository(this._dao);

  final NotesDao _dao;

  // ---------------------------------------------------------------------------
  // VERSE COMMENTS
  // ---------------------------------------------------------------------------

  Future<List<domain.VerseComment>> getVerseComments({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final values = await _dao.getVerseComments(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    return values.map(_mapVerseComment).toList();
  }

  Stream<List<domain.VerseComment>> watchVerseComments({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return _dao
        .watchVerseComments(
          versionId: versionId,
          bookId: bookId,
          chapterNumber: chapterNumber,
          verseNumber: verseNumber,
        )
        .map((values) => values.map(_mapVerseComment).toList());
  }

  /// Retrieves every verse comment.
  Future<List<domain.VerseComment>> getAllVerseComments() async {
    final values = await _dao.getAllVerseComments();

    return values.map(_mapVerseComment).toList();
  }

  /// Watches all verse comments for database changes.
  Stream<List<domain.VerseComment>> watchAllVerseComments() {
    return _dao.watchAllVerseComments().map(
      (values) => values.map(_mapVerseComment).toList(),
    );
  }

  Future<void> addVerseComment({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
    required String content,
  }) async {
    await _dao.addVerseComment(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
      content: content,
    );
  }

  Future<void> updateVerseComment({
    required int id,
    required String content,
  }) async {
    await _dao.updateVerseComment(id: id, content: content);
  }

  Future<void> deleteVerseComment(int id) async {
    await _dao.deleteVerseComment(id);
  }

  // ---------------------------------------------------------------------------
  // CHAPTER COMMENTS
  // ---------------------------------------------------------------------------

  Future<List<domain.ChapterComment>> getChapterComments({
    required int versionId,
    required int bookId,
    required int chapterNumber,
  }) async {
    final values = await _dao.getChapterComments(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
    );

    return values.map(_mapChapterComment).toList();
  }

  Stream<List<domain.ChapterComment>> watchChapterComments({
    required int versionId,
    required int bookId,
    required int chapterNumber,
  }) {
    return _dao
        .watchChapterComments(
          versionId: versionId,
          bookId: bookId,
          chapterNumber: chapterNumber,
        )
        .map((values) => values.map(_mapChapterComment).toList());
  }

  /// Retrieves every chapter comment.
  Future<List<domain.ChapterComment>> getAllChapterComments() async {
    final values = await _dao.getAllChapterComments();

    return values.map(_mapChapterComment).toList();
  }

  /// Watches all chapter comments for database changes.
  Stream<List<domain.ChapterComment>> watchAllChapterComments() {
    return _dao.watchAllChapterComments().map(
      (values) => values.map(_mapChapterComment).toList(),
    );
  }

  Future<void> addChapterComment({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required String content,
  }) async {
    await _dao.addChapterComment(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      content: content,
    );
  }

  Future<void> updateChapterComment({
    required int id,
    required String content,
  }) async {
    await _dao.updateChapterComment(id: id, content: content);
  }

  Future<void> deleteChapterComment(int id) async {
    await _dao.deleteChapterComment(id);
  }

  // ---------------------------------------------------------------------------
  // GENERAL NOTES
  // ---------------------------------------------------------------------------

  Future<List<domain.Note>> getNotes() async {
    final values = await _dao.getAllNotes();

    return values.map(_mapNote).toList();
  }

  Stream<List<domain.Note>> watchNotes() {
    return _dao.watchAllNotes().map((values) => values.map(_mapNote).toList());
  }

  Future<void> addNote({
    required String title,
    required String content,
    int? versionId,
    int? bookId,
    int? chapterId,
    int? chapterNumber,
    int? verseNumber,
  }) async {
    await _dao.addNote(
      title: title,
      content: content,
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );
  }

  Future<void> updateNote({
    required int id,
    required String title,
    required String content,
  }) async {
    await _dao.updateNote(id: id, title: title, content: content);
  }

  Future<void> deleteNote(int id) async {
    await _dao.deleteNote(id);
  }

  Future<List<domain.Note>> getNotesForReference({
    required int versionId,
    required int bookId,
    int? chapterNumber,
    int? verseNumber,
  }) async {
    final values = await _dao.getNotesForReference(
      versionId: versionId,
      bookId: bookId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );

    return values.map(_mapNote).toList();
  }

  Stream<List<domain.Note>> watchNotesForReference({
    required int versionId,
    required int bookId,
    int? chapterNumber,
    int? verseNumber,
  }) {
    return _dao
        .watchNotesForReference(
          versionId: versionId,
          bookId: bookId,
          chapterNumber: chapterNumber,
          verseNumber: verseNumber,
        )
        .map((values) => values.map(_mapNote).toList());
  }

  // ---------------------------------------------------------------------------
  // DATABASE-TO-DOMAIN MAPPERS
  // ---------------------------------------------------------------------------

  domain.VerseComment _mapVerseComment(VerseComment value) {
    return domain.VerseComment(
      id: value.id,
      versionId: value.versionId,
      bookId: value.bookId,
      chapterId: value.chapterId,
      chapterNumber: value.chapterNumber,
      verseNumber: value.verseNumber,
      content: value.content,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }

  domain.ChapterComment _mapChapterComment(ChapterComment value) {
    return domain.ChapterComment(
      id: value.id,
      versionId: value.versionId,
      bookId: value.bookId,
      chapterId: value.chapterId,
      chapterNumber: value.chapterNumber,
      content: value.content,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }

  domain.Note _mapNote(Note value) {
    return domain.Note(
      id: value.id,
      title: value.title,
      content: value.content,
      versionId: value.versionId,
      bookId: value.bookId,
      chapterId: value.chapterId,
      chapterNumber: value.chapterNumber,
      verseNumber: value.verseNumber,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }
}
