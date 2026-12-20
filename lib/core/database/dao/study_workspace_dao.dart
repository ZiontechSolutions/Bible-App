import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/study_workspace_tables.dart';

part 'study_workspace_dao.g.dart';

@DriftAccessor(
  tables: [
    StudyWorkspaces,
    StudyWorkspaceVerses,
    StudyWorkspaceObservations,
    StudyWorkspaceResearchExcerpts,
  ],
)
class StudyWorkspaceDao extends DatabaseAccessor<AppDatabase>
    with _$StudyWorkspaceDaoMixin {
  StudyWorkspaceDao(super.db);

  // ---------------------------------------------------------------------------
  // STUDIES
  // ---------------------------------------------------------------------------

  /// Returns all studies, with the most recently updated study first.
  Future<List<StudyWorkspace>> getAllStudies() {
    return (select(studyWorkspaces)..orderBy([
          (table) => OrderingTerm(
            expression: table.updatedAt,
            mode: OrderingMode.desc,
          ),
          (table) =>
              OrderingTerm(expression: table.id, mode: OrderingMode.desc),
        ]))
        .get();
  }

  /// Watches all studies.
  Stream<List<StudyWorkspace>> watchAllStudies() {
    return (select(studyWorkspaces)..orderBy([
          (table) => OrderingTerm(
            expression: table.updatedAt,
            mode: OrderingMode.desc,
          ),
          (table) =>
              OrderingTerm(expression: table.id, mode: OrderingMode.desc),
        ]))
        .watch();
  }

  /// Gets a study by its ID.
  Future<StudyWorkspace?> getStudyById(int studyId) {
    return (select(
      studyWorkspaces,
    )..where((table) => table.id.equals(studyId))).getSingleOrNull();
  }

  /// Watches a single study.
  Stream<StudyWorkspace?> watchStudyById(int studyId) {
    return (select(
      studyWorkspaces,
    )..where((table) => table.id.equals(studyId))).watchSingleOrNull();
  }

  /// Creates a study and returns its generated ID.
  Future<int> createStudy({required String title, String? description}) async {
    final normalizedTitle = title.trim();

    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(
        title,
        'title',
        'A study title cannot be empty.',
      );
    }

    return into(studyWorkspaces).insert(
      StudyWorkspacesCompanion.insert(
        title: normalizedTitle,
        description: Value(_normalizeOptionalText(description)),
      ),
    );
  }

  /// Updates a study's title and description.
  Future<bool> updateStudy({
    required int studyId,
    required String title,
    String? description,
  }) async {
    final normalizedTitle = title.trim();

    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(
        title,
        'title',
        'A study title cannot be empty.',
      );
    }

    final updatedRows =
        await (update(
          studyWorkspaces,
        )..where((table) => table.id.equals(studyId))).write(
          StudyWorkspacesCompanion(
            title: Value(normalizedTitle),
            description: Value(_normalizeOptionalText(description)),
            updatedAt: Value(DateTime.now()),
          ),
        );

    return updatedRows > 0;
  }

  /// Deletes a study and all of its associated content.
  ///
  /// This operation is transactional. If any deletion fails, the transaction
  /// is rolled back rather than leaving a partially deleted study.
  Future<void> deleteStudy(int studyId) {
    return transaction(() async {
      await customStatement(
        'DELETE FROM study_collections WHERE study_id = ?',
        [studyId],
      );
      await (delete(
        studyWorkspaceVerses,
      )..where((table) => table.studyId.equals(studyId))).go();

      await (delete(
        studyWorkspaceObservations,
      )..where((table) => table.studyId.equals(studyId))).go();

      await (delete(
        studyWorkspaceResearchExcerpts,
      )..where((table) => table.studyId.equals(studyId))).go();

      await (delete(
        studyWorkspaces,
      )..where((table) => table.id.equals(studyId))).go();
    });
  }

  // ---------------------------------------------------------------------------
  // COLLECTED BIBLE VERSES
  // ---------------------------------------------------------------------------

  /// Gets all verses collected in a study.
  ///
  /// Results are ordered by their addition time.
  Future<List<StudyWorkspaceVerse>> getStudyVerses(int studyId) {
    return (select(studyWorkspaceVerses)
          ..where((table) => table.studyId.equals(studyId))
          ..orderBy([
            (table) => OrderingTerm(
              expression: table.createdAt,
              mode: OrderingMode.asc,
            ),
            (table) =>
                OrderingTerm(expression: table.id, mode: OrderingMode.asc),
          ]))
        .get();
  }

  /// Watches collected verses in a study.
  Stream<List<StudyWorkspaceVerse>> watchStudyVerses(int studyId) {
    return (select(studyWorkspaceVerses)
          ..where((table) => table.studyId.equals(studyId))
          ..orderBy([
            (table) => OrderingTerm(
              expression: table.createdAt,
              mode: OrderingMode.asc,
            ),
            (table) =>
                OrderingTerm(expression: table.id, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  /// Adds a verse to a study and returns its generated ID.
  Future<int> addStudyVerse({
    required int studyId,
    required int versionId,
    required int bookId,
    int? chapterId,
    required int chapterNumber,
    required int verseNumber,
    required String bookName,
    required String translationName,
    required String verseText,
    String? annotation,
  }) async {
    _validatePositiveId(studyId, 'studyId');
    _validatePositiveId(versionId, 'versionId');
    _validatePositiveId(bookId, 'bookId');
    _validatePositiveId(chapterNumber, 'chapterNumber');
    _validatePositiveId(verseNumber, 'verseNumber');

    final normalizedBookName = bookName.trim();
    final normalizedTranslationName = translationName.trim();
    final normalizedVerseText = verseText.trim();

    if (normalizedBookName.isEmpty) {
      throw ArgumentError.value(
        bookName,
        'bookName',
        'The book name cannot be empty.',
      );
    }

    if (normalizedTranslationName.isEmpty) {
      throw ArgumentError.value(
        translationName,
        'translationName',
        'The translation name cannot be empty.',
      );
    }

    if (normalizedVerseText.isEmpty) {
      throw ArgumentError.value(
        verseText,
        'verseText',
        'The verse text cannot be empty.',
      );
    }

    return into(studyWorkspaceVerses).insert(
      StudyWorkspaceVersesCompanion.insert(
        studyId: studyId,
        versionId: versionId,
        bookId: bookId,
        chapterId: Value(chapterId),
        chapterNumber: chapterNumber,
        verseNumber: verseNumber,
        bookName: normalizedBookName,
        translationName: normalizedTranslationName,
        verseText: normalizedVerseText,
        annotation: Value(_normalizeOptionalText(annotation)),
      ),
    );
  }

  /// Updates the annotation attached to a collected verse.
  Future<bool> updateStudyVerseAnnotation({
    required int verseId,
    required String? annotation,
  }) async {
    final updatedRows =
        await (update(
          studyWorkspaceVerses,
        )..where((table) => table.id.equals(verseId))).write(
          StudyWorkspaceVersesCompanion(
            annotation: Value(_normalizeOptionalText(annotation)),
            updatedAt: Value(DateTime.now()),
          ),
        );

    return updatedRows > 0;
  }

  /// Removes a collected verse from a study.
  Future<int> removeStudyVerse(int verseId) {
    return (delete(
      studyWorkspaceVerses,
    )..where((table) => table.id.equals(verseId))).go();
  }

  // ---------------------------------------------------------------------------
  // OBSERVATIONS
  // ---------------------------------------------------------------------------

  /// Gets all observations belonging to a study.
  Future<List<StudyWorkspaceObservation>> getStudyObservations(int studyId) {
    return (select(studyWorkspaceObservations)
          ..where((table) => table.studyId.equals(studyId))
          ..orderBy([
            (table) => OrderingTerm(
              expression: table.updatedAt,
              mode: OrderingMode.desc,
            ),
            (table) =>
                OrderingTerm(expression: table.id, mode: OrderingMode.desc),
          ]))
        .get();
  }

  /// Watches observations belonging to a study.
  Stream<List<StudyWorkspaceObservation>> watchStudyObservations(int studyId) {
    return (select(studyWorkspaceObservations)
          ..where((table) => table.studyId.equals(studyId))
          ..orderBy([
            (table) => OrderingTerm(
              expression: table.updatedAt,
              mode: OrderingMode.desc,
            ),
            (table) =>
                OrderingTerm(expression: table.id, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  /// Adds an observation to a study.
  Future<int> addStudyObservation({
    required int studyId,
    String title = '',
    required String content,
    String? reference,
  }) async {
    _validatePositiveId(studyId, 'studyId');

    final normalizedContent = content.trim();

    if (normalizedContent.isEmpty) {
      throw ArgumentError.value(
        content,
        'content',
        'An observation cannot be empty.',
      );
    }

    return into(studyWorkspaceObservations).insert(
      StudyWorkspaceObservationsCompanion.insert(
        studyId: studyId,
        title: Value(title.trim()),
        content: normalizedContent,
        reference: Value(_normalizeOptionalText(reference)),
      ),
    );
  }

  /// Updates an observation.
  Future<bool> updateStudyObservation({
    required int observationId,
    required String title,
    required String content,
    String? reference,
  }) async {
    final normalizedContent = content.trim();

    if (normalizedContent.isEmpty) {
      throw ArgumentError.value(
        content,
        'content',
        'An observation cannot be empty.',
      );
    }

    final updatedRows =
        await (update(
          studyWorkspaceObservations,
        )..where((table) => table.id.equals(observationId))).write(
          StudyWorkspaceObservationsCompanion(
            title: Value(title.trim()),
            content: Value(normalizedContent),
            reference: Value(_normalizeOptionalText(reference)),
            updatedAt: Value(DateTime.now()),
          ),
        );

    return updatedRows > 0;
  }

  /// Deletes an observation.
  Future<int> deleteStudyObservation(int observationId) {
    return (delete(
      studyWorkspaceObservations,
    )..where((table) => table.id.equals(observationId))).go();
  }

  // ---------------------------------------------------------------------------
  // RESEARCH EXCERPTS
  // ---------------------------------------------------------------------------

  /// Gets all research excerpts belonging to a study.
  Future<List<StudyWorkspaceResearchExcerpt>> getStudyResearchExcerpts(
    int studyId,
  ) {
    return (select(studyWorkspaceResearchExcerpts)
          ..where((table) => table.studyId.equals(studyId))
          ..orderBy([
            (table) => OrderingTerm(
              expression: table.updatedAt,
              mode: OrderingMode.desc,
            ),
            (table) =>
                OrderingTerm(expression: table.id, mode: OrderingMode.desc),
          ]))
        .get();
  }

  /// Watches research excerpts belonging to a study.
  Stream<List<StudyWorkspaceResearchExcerpt>> watchStudyResearchExcerpts(
    int studyId,
  ) {
    return (select(studyWorkspaceResearchExcerpts)
          ..where((table) => table.studyId.equals(studyId))
          ..orderBy([
            (table) => OrderingTerm(
              expression: table.updatedAt,
              mode: OrderingMode.desc,
            ),
            (table) =>
                OrderingTerm(expression: table.id, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  /// Adds a research excerpt.
  Future<int> addStudyResearchExcerpt({
    required int studyId,
    required String title,
    required String excerpt,
    required String sourceTitle,
    String? sourceReference,
    String? author,
    String? bibleReference,
  }) async {
    _validatePositiveId(studyId, 'studyId');

    final normalizedTitle = title.trim();
    final normalizedExcerpt = excerpt.trim();
    final normalizedSourceTitle = sourceTitle.trim();

    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(
        title,
        'title',
        'A research excerpt title cannot be empty.',
      );
    }

    if (normalizedExcerpt.isEmpty) {
      throw ArgumentError.value(
        excerpt,
        'excerpt',
        'A research excerpt cannot be empty.',
      );
    }

    if (normalizedSourceTitle.isEmpty) {
      throw ArgumentError.value(
        sourceTitle,
        'sourceTitle',
        'The source title cannot be empty.',
      );
    }

    return into(studyWorkspaceResearchExcerpts).insert(
      StudyWorkspaceResearchExcerptsCompanion.insert(
        studyId: studyId,
        title: normalizedTitle,
        excerpt: normalizedExcerpt,
        sourceTitle: normalizedSourceTitle,
        sourceReference: Value(_normalizeOptionalText(sourceReference)),
        author: Value(_normalizeOptionalText(author)),
        bibleReference: Value(_normalizeOptionalText(bibleReference)),
      ),
    );
  }

  /// Updates a research excerpt and its source details.
  Future<bool> updateStudyResearchExcerpt({
    required int excerptId,
    required String title,
    required String excerpt,
    required String sourceTitle,
    String? sourceReference,
    String? author,
    String? bibleReference,
  }) async {
    final normalizedTitle = title.trim();
    final normalizedExcerpt = excerpt.trim();
    final normalizedSourceTitle = sourceTitle.trim();

    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(
        title,
        'title',
        'A research excerpt title cannot be empty.',
      );
    }

    if (normalizedExcerpt.isEmpty) {
      throw ArgumentError.value(
        excerpt,
        'excerpt',
        'A research excerpt cannot be empty.',
      );
    }

    if (normalizedSourceTitle.isEmpty) {
      throw ArgumentError.value(
        sourceTitle,
        'sourceTitle',
        'The source title cannot be empty.',
      );
    }

    final updatedRows =
        await (update(
          studyWorkspaceResearchExcerpts,
        )..where((table) => table.id.equals(excerptId))).write(
          StudyWorkspaceResearchExcerptsCompanion(
            title: Value(normalizedTitle),
            excerpt: Value(normalizedExcerpt),
            sourceTitle: Value(normalizedSourceTitle),
            sourceReference: Value(_normalizeOptionalText(sourceReference)),
            author: Value(_normalizeOptionalText(author)),
            bibleReference: Value(_normalizeOptionalText(bibleReference)),
            updatedAt: Value(DateTime.now()),
          ),
        );

    return updatedRows > 0;
  }

  /// Deletes a research excerpt.
  Future<int> deleteStudyResearchExcerpt(int excerptId) {
    return (delete(
      studyWorkspaceResearchExcerpts,
    )..where((table) => table.id.equals(excerptId))).go();
  }

  // ---------------------------------------------------------------------------
  // VALIDATION HELPERS
  // ---------------------------------------------------------------------------

  static String? _normalizeOptionalText(String? value) {
    final normalized = value?.trim();

    if (normalized == null || normalized.isEmpty) {
      return null;
    }

    return normalized;
  }

  static void _validatePositiveId(int value, String fieldName) {
    if (value <= 0) {
      throw ArgumentError.value(
        value,
        fieldName,
        'The value must be greater than zero.',
      );
    }
  }
}
