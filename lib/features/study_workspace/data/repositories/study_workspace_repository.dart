import 'package:bible_app/core/database/app_database.dart';

import '../../../../core/database/dao/study_workspace_dao.dart';

/// Repository for the offline Bible Study Workspace.
///
/// This repository delegates persistence to [StudyWorkspaceDao].
/// It provides a single interface for managing studies, collected Bible
/// verses, personal observations, and research excerpts.
///
/// No network connection is required.
class StudyWorkspaceRepository {
  StudyWorkspaceRepository(this._dao);

  final StudyWorkspaceDao _dao;

  // ===========================================================================
  // STUDIES
  // ===========================================================================

  /// Retrieves all studies, ordered by most recently updated.
  Future<List<StudyWorkspace>> getAllStudies() {
    return _dao.getAllStudies();
  }

  /// Watches all studies for changes.
  Stream<List<StudyWorkspace>> watchAllStudies() {
    return _dao.watchAllStudies();
  }

  /// Retrieves a study by its ID.
  Future<StudyWorkspace?> getStudyById(int studyId) {
    _validateId(studyId, 'studyId');
    return _dao.getStudyById(studyId);
  }

  /// Watches a study for changes.
  Stream<StudyWorkspace?> watchStudyById(int studyId) {
    _validateId(studyId, 'studyId');
    return _dao.watchStudyById(studyId);
  }

  /// Creates a new named study and returns its ID.
  ///
  /// The title is required. The description is optional.
  Future<int> createStudy({required String title, String? description}) {
    _validateRequiredText(title, 'title');
    return _dao.createStudy(
      title: title.trim(),
      description: _normalizeOptionalText(description),
    );
  }

  /// Renames a study and optionally updates its description.
  Future<bool> updateStudy({
    required int studyId,
    required String title,
    String? description,
  }) {
    _validateId(studyId, 'studyId');
    _validateRequiredText(title, 'title');

    return _dao.updateStudy(
      studyId: studyId,
      title: title.trim(),
      description: _normalizeOptionalText(description),
    );
  }

  /// Deletes a study and all its associated verses, observations,
  /// and research excerpts.
  Future<void> deleteStudy(int studyId) {
    _validateId(studyId, 'studyId');
    return _dao.deleteStudy(studyId);
  }

  // ===========================================================================
  // COLLECTED BIBLE VERSES
  // ===========================================================================

  /// Retrieves the verses collected in a study.
  Future<List<StudyWorkspaceVerse>> getStudyVerses(int studyId) {
    _validateId(studyId, 'studyId');
    return _dao.getStudyVerses(studyId);
  }

  /// Watches the collected verses in a study.
  Stream<List<StudyWorkspaceVerse>> watchStudyVerses(int studyId) {
    _validateId(studyId, 'studyId');
    return _dao.watchStudyVerses(studyId);
  }

  /// Adds a Bible verse to a study.
  ///
  /// Both the verse text and its reference information are stored locally.
  /// The translation name and book name are cached so that the study can
  /// display its reference without depending on a live database lookup.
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
  }) {
    _validateId(studyId, 'studyId');
    _validateId(versionId, 'versionId');
    _validateId(bookId, 'bookId');
    _validateId(chapterNumber, 'chapterNumber');
    _validateId(verseNumber, 'verseNumber');
    _validateRequiredText(bookName, 'bookName');
    _validateRequiredText(translationName, 'translationName');
    _validateRequiredText(verseText, 'verseText');

    if (chapterId != null) {
      _validateId(chapterId, 'chapterId');
    }

    return _dao.addStudyVerse(
      studyId: studyId,
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
      bookName: bookName.trim(),
      translationName: translationName.trim(),
      verseText: verseText.trim(),
      annotation: _normalizeOptionalText(annotation),
    );
  }

  /// Updates a note attached to a collected verse.
  Future<bool> updateStudyVerseAnnotation({
    required int verseId,
    required String? annotation,
  }) {
    _validateId(verseId, 'verseId');

    return _dao.updateStudyVerseAnnotation(
      verseId: verseId,
      annotation: _normalizeOptionalText(annotation),
    );
  }

  /// Removes a collected verse from a study.
  Future<int> removeStudyVerse(int verseId) {
    _validateId(verseId, 'verseId');
    return _dao.removeStudyVerse(verseId);
  }

  // ===========================================================================
  // OBSERVATIONS
  // ===========================================================================

  /// Retrieves all observations belonging to a study.
  Future<List<StudyWorkspaceObservation>> getStudyObservations(int studyId) {
    _validateId(studyId, 'studyId');
    return _dao.getStudyObservations(studyId);
  }

  /// Watches observations belonging to a study.
  Stream<List<StudyWorkspaceObservation>> watchStudyObservations(int studyId) {
    _validateId(studyId, 'studyId');
    return _dao.watchStudyObservations(studyId);
  }

  /// Adds an observation to a study.
  ///
  /// An observation may optionally include a title and Bible reference.
  Future<int> addStudyObservation({
    required int studyId,
    String title = '',
    required String content,
    String? reference,
  }) {
    _validateId(studyId, 'studyId');
    _validateRequiredText(content, 'content');

    return _dao.addStudyObservation(
      studyId: studyId,
      title: title.trim(),
      content: content.trim(),
      reference: _normalizeOptionalText(reference),
    );
  }

  /// Updates an existing observation.
  Future<bool> updateStudyObservation({
    required int observationId,
    required String title,
    required String content,
    String? reference,
  }) {
    _validateId(observationId, 'observationId');
    _validateRequiredText(content, 'content');

    return _dao.updateStudyObservation(
      observationId: observationId,
      title: title.trim(),
      content: content.trim(),
      reference: _normalizeOptionalText(reference),
    );
  }

  /// Deletes an observation.
  Future<int> deleteStudyObservation(int observationId) {
    _validateId(observationId, 'observationId');
    return _dao.deleteStudyObservation(observationId);
  }

  // ===========================================================================
  // RESEARCH EXCERPTS
  // ===========================================================================

  /// Retrieves all research excerpts belonging to a study.
  Future<List<StudyWorkspaceResearchExcerpt>> getStudyResearchExcerpts(
    int studyId,
  ) {
    _validateId(studyId, 'studyId');
    return _dao.getStudyResearchExcerpts(studyId);
  }

  /// Watches research excerpts belonging to a study.
  Stream<List<StudyWorkspaceResearchExcerpt>> watchStudyResearchExcerpts(
    int studyId,
  ) {
    _validateId(studyId, 'studyId');
    return _dao.watchStudyResearchExcerpts(studyId);
  }

  /// Adds a research excerpt with its source details.
  Future<int> addStudyResearchExcerpt({
    required int studyId,
    required String title,
    required String excerpt,
    required String sourceTitle,
    String? sourceReference,
    String? author,
    String? bibleReference,
  }) {
    _validateId(studyId, 'studyId');
    _validateRequiredText(title, 'title');
    _validateRequiredText(excerpt, 'excerpt');
    _validateRequiredText(sourceTitle, 'sourceTitle');

    return _dao.addStudyResearchExcerpt(
      studyId: studyId,
      title: title.trim(),
      excerpt: excerpt.trim(),
      sourceTitle: sourceTitle.trim(),
      sourceReference: _normalizeOptionalText(sourceReference),
      author: _normalizeOptionalText(author),
      bibleReference: _normalizeOptionalText(bibleReference),
    );
  }

  /// Updates a research excerpt and its source information.
  Future<bool> updateStudyResearchExcerpt({
    required int excerptId,
    required String title,
    required String excerpt,
    required String sourceTitle,
    String? sourceReference,
    String? author,
    String? bibleReference,
  }) {
    _validateId(excerptId, 'excerptId');
    _validateRequiredText(title, 'title');
    _validateRequiredText(excerpt, 'excerpt');
    _validateRequiredText(sourceTitle, 'sourceTitle');

    return _dao.updateStudyResearchExcerpt(
      excerptId: excerptId,
      title: title.trim(),
      excerpt: excerpt.trim(),
      sourceTitle: sourceTitle.trim(),
      sourceReference: _normalizeOptionalText(sourceReference),
      author: _normalizeOptionalText(author),
      bibleReference: _normalizeOptionalText(bibleReference),
    );
  }

  /// Deletes a research excerpt.
  Future<int> deleteStudyResearchExcerpt(int excerptId) {
    _validateId(excerptId, 'excerptId');
    return _dao.deleteStudyResearchExcerpt(excerptId);
  }

  // ===========================================================================
  // VALIDATION HELPERS
  // ===========================================================================

  /// Ensures an ID or number expected to be positive is valid.
  static void _validateId(int value, String fieldName) {
    if (value <= 0) {
      throw ArgumentError.value(
        value,
        fieldName,
        'The value must be greater than zero.',
      );
    }
  }

  /// Ensures required text is not empty or whitespace-only.
  static void _validateRequiredText(String value, String fieldName) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(
        value,
        fieldName,
        'This field cannot be empty.',
      );
    }
  }

  /// Converts blank optional text into null.
  static String? _normalizeOptionalText(String? value) {
    final normalized = value?.trim();

    if (normalized == null || normalized.isEmpty) {
      return null;
    }

    return normalized;
  }
}
