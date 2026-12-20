import 'package:bible_app/core/database/tables/notes_tables.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';

part 'notes_dao.g.dart';

@DriftAccessor(tables: [VerseComments, ChapterComments, Notes])
class NotesDao extends DatabaseAccessor<AppDatabase> with _$NotesDaoMixin {
  NotesDao(super.db);

  // ---------------------------------------------------------------------------
  // All saved comments
  // ---------------------------------------------------------------------------

  Future<List<VerseComment>> getAllVerseComments() {
    return (select(
      verseComments,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])).get();
  }

  Stream<List<VerseComment>> watchAllVerseComments() {
    return (select(
      verseComments,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])).watch();
  }

  Future<List<ChapterComment>> getAllChapterComments() {
    return (select(
      chapterComments,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])).get();
  }

  Stream<List<ChapterComment>> watchAllChapterComments() {
    return (select(
      chapterComments,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])).watch();
  }

  // ---------------------------------------------------------------------------
  // Verse comments
  // ---------------------------------------------------------------------------

  Future<List<VerseComment>> getVerseComments({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return (select(verseComments)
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

  Stream<List<VerseComment>> watchVerseComments({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return (select(verseComments)
          ..where(
            (tbl) =>
                tbl.versionId.equals(versionId) &
                tbl.bookId.equals(bookId) &
                tbl.chapterNumber.equals(chapterNumber) &
                tbl.verseNumber.equals(verseNumber),
          )
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .watch();
  }

  Future<int> addVerseComment({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
    required String content,
  }) {
    return into(verseComments).insert(
      VerseCommentsCompanion.insert(
        versionId: versionId,
        bookId: bookId,
        chapterId: chapterId,
        chapterNumber: chapterNumber,
        verseNumber: verseNumber,
        content: content,
      ),
    );
  }

  Future<int> updateVerseComment({required int id, required String content}) {
    return (update(verseComments)..where((tbl) => tbl.id.equals(id))).write(
      VerseCommentsCompanion(
        content: Value(content),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> deleteVerseComment(int id) {
    return (delete(verseComments)..where((tbl) => tbl.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Chapter comments
  // ---------------------------------------------------------------------------

  Future<List<ChapterComment>> getChapterComments({
    required int versionId,
    required int bookId,
    required int chapterNumber,
  }) {
    return (select(chapterComments)
          ..where(
            (tbl) =>
                tbl.versionId.equals(versionId) &
                tbl.bookId.equals(bookId) &
                tbl.chapterNumber.equals(chapterNumber),
          )
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .get();
  }

  Stream<List<ChapterComment>> watchChapterComments({
    required int versionId,
    required int bookId,
    required int chapterNumber,
  }) {
    return (select(chapterComments)
          ..where(
            (tbl) =>
                tbl.versionId.equals(versionId) &
                tbl.bookId.equals(bookId) &
                tbl.chapterNumber.equals(chapterNumber),
          )
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .watch();
  }

  Future<int> addChapterComment({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required String content,
  }) {
    return into(chapterComments).insert(
      ChapterCommentsCompanion.insert(
        versionId: versionId,
        bookId: bookId,
        chapterId: chapterId,
        chapterNumber: chapterNumber,
        content: content,
      ),
    );
  }

  Future<int> updateChapterComment({required int id, required String content}) {
    return (update(chapterComments)..where((tbl) => tbl.id.equals(id))).write(
      ChapterCommentsCompanion(
        content: Value(content),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> deleteChapterComment(int id) {
    return (delete(chapterComments)..where((tbl) => tbl.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // General notes
  // ---------------------------------------------------------------------------

  Future<List<Note>> getAllNotes() {
    return (select(
      notes,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])).get();
  }

  Stream<List<Note>> watchAllNotes() {
    return (select(
      notes,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)])).watch();
  }

  Future<int> addNote({
    required String title,
    required String content,
    int? versionId,
    int? bookId,
    int? chapterId,
    int? chapterNumber,
    int? verseNumber,
  }) {
    return into(notes).insert(
      NotesCompanion.insert(
        title: title,
        content: content,
        versionId: Value(versionId),
        bookId: Value(bookId),
        chapterId: Value(chapterId),
        chapterNumber: Value(chapterNumber),
        verseNumber: Value(verseNumber),
      ),
    );
  }

  Future<int> updateNote({
    required int id,
    required String title,
    required String content,
  }) {
    return (update(notes)..where((tbl) => tbl.id.equals(id))).write(
      NotesCompanion(
        title: Value(title),
        content: Value(content),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> deleteNote(int id) {
    return (delete(notes)..where((tbl) => tbl.id.equals(id))).go();
  }

  Future<List<Note>> getNotesForReference({
    required int versionId,
    required int bookId,
    int? chapterNumber,
    int? verseNumber,
  }) {
    final query = select(notes)
      ..where(
        (tbl) => tbl.versionId.equals(versionId) & tbl.bookId.equals(bookId),
      );

    if (chapterNumber != null) {
      query.where((tbl) => tbl.chapterNumber.equals(chapterNumber));
    }

    if (verseNumber != null) {
      query.where((tbl) => tbl.verseNumber.equals(verseNumber));
    }

    query.orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)]);

    return query.get();
  }

  Stream<List<Note>> watchNotesForReference({
    required int versionId,
    required int bookId,
    int? chapterNumber,
    int? verseNumber,
  }) {
    final query = select(notes)
      ..where(
        (tbl) => tbl.versionId.equals(versionId) & tbl.bookId.equals(bookId),
      );
    if (chapterNumber != null) {
      query.where((tbl) => tbl.chapterNumber.equals(chapterNumber));
    }
    if (verseNumber != null) {
      query.where((tbl) => tbl.verseNumber.equals(verseNumber));
    }
    query.orderBy([(tbl) => OrderingTerm.desc(tbl.updatedAt)]);
    return query.watch();
  }
}
