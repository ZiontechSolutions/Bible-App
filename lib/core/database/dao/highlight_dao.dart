import 'package:bible_app/core/database/tables/highlight_tables.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';

part 'highlight_dao.g.dart';

@DriftAccessor(tables: [Highlights])
class HighlightDao extends DatabaseAccessor<AppDatabase>
    with _$HighlightDaoMixin {
  HighlightDao(super.db);

  // ---------------------------------------------------------------------------
  // Read all
  // ---------------------------------------------------------------------------

  Future<List<Highlight>> getAll() {
    return (select(
      highlights,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])).get();
  }

  Stream<List<Highlight>> watchAll() {
    return (select(
      highlights,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])).watch();
  }

  // ---------------------------------------------------------------------------
  // Read highlights for one verse
  // ---------------------------------------------------------------------------

  Future<List<Highlight>> getForVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return (select(highlights)
          ..where(
            (tbl) =>
                tbl.versionId.equals(versionId) &
                tbl.bookId.equals(bookId) &
                tbl.chapterNumber.equals(chapterNumber) &
                tbl.verseNumber.equals(verseNumber),
          )
          ..orderBy([
            (tbl) => OrderingTerm.asc(tbl.startOffset),
            (tbl) => OrderingTerm.asc(tbl.endOffset),
          ]))
        .get();
  }

  // ---------------------------------------------------------------------------
  // Add highlight
  // ---------------------------------------------------------------------------

  Future<int> addHighlight({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
    required int startOffset,
    required int endOffset,
    required String selectedText,
    required String color,
  }) {
    // Never allow a zero-length or reversed range into the database.
    if (startOffset < 0) {
      throw ArgumentError.value(
        startOffset,
        'startOffset',
        'Cannot be negative.',
      );
    }

    if (endOffset <= startOffset) {
      throw ArgumentError('endOffset must be greater than startOffset.');
    }

    if (selectedText.trim().isEmpty) {
      throw ArgumentError('selectedText cannot be empty.');
    }

    if (color.trim().isEmpty) {
      throw ArgumentError('color cannot be empty.');
    }

    return into(highlights).insert(
      HighlightsCompanion.insert(
        versionId: versionId,
        bookId: bookId,
        chapterId: chapterId,
        chapterNumber: chapterNumber,
        verseNumber: verseNumber,
        startOffset: startOffset,
        endOffset: endOffset,
        selectedText: selectedText,
        color: color,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Update colour
  // ---------------------------------------------------------------------------

  Future<int> updateColor({required int id, required String color}) {
    if (color.trim().isEmpty) {
      throw ArgumentError('color cannot be empty.');
    }

    return (update(highlights)..where((tbl) => tbl.id.equals(id))).write(
      HighlightsCompanion(
        color: Value(color),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Delete one
  // ---------------------------------------------------------------------------

  Future<int> deleteHighlight(int id) {
    return (delete(highlights)..where((tbl) => tbl.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Delete all highlights for a verse
  // ---------------------------------------------------------------------------

  Future<int> deleteForVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) {
    return (delete(highlights)..where(
          (tbl) =>
              tbl.versionId.equals(versionId) &
              tbl.bookId.equals(bookId) &
              tbl.chapterNumber.equals(chapterNumber) &
              tbl.verseNumber.equals(verseNumber),
        ))
        .go();
  }
}
