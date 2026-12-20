import 'package:drift/drift.dart';

/// Stores named Bible study workspaces.
///
/// Each study can contain Bible verses, observations, and research excerpts.
@DataClassName('StudyWorkspace')
class StudyWorkspaces extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get title => text().withLength(min: 1, max: 200)();

  TextColumn get description => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [];
}

/// Stores Bible verses collected in a study.
///
/// Reference information is cached so that the saved reference remains
/// available even when displaying the study independently of the reader.
@TableIndex(name: 'study_verses_study_index', columns: {#studyId})
@TableIndex(
  name: 'study_verses_reference_index',
  columns: {#versionId, #bookId, #chapterNumber, #verseNumber},
)
@DataClassName('StudyWorkspaceVerse')
class StudyWorkspaceVerses extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get studyId => integer()();

  /// Identifier of the Bible translation in the bundled Bible database.
  IntColumn get versionId => integer()();

  /// Identifier of the book in the bundled Bible database.
  IntColumn get bookId => integer()();

  /// Chapter identifier in the bundled Bible database, when available.
  IntColumn get chapterId => integer().nullable()();

  IntColumn get chapterNumber => integer()();

  IntColumn get verseNumber => integer()();

  /// Cached book name, such as Genesis or Yohana.
  TextColumn get bookName => text()();

  /// Cached translation name, such as KJV or Swahili Bible.
  TextColumn get translationName => text()();

  /// The Bible verse text at the time it was added to the study.
  TextColumn get verseText => text()();

  /// Optional user annotation specific to this collected verse.
  TextColumn get annotation => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Stores personal observations belonging to a study.
@TableIndex(name: 'study_observations_study_index', columns: {#studyId})
@DataClassName('StudyWorkspaceObservation')
class StudyWorkspaceObservations extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get studyId => integer()();

  TextColumn get title => text().withDefault(const Constant(''))();

  TextColumn get content => text()();

  /// Optional Bible reference associated with the observation.
  TextColumn get reference => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Stores research excerpts and their source information.
@TableIndex(name: 'study_research_study_index', columns: {#studyId})
@DataClassName('StudyWorkspaceResearchExcerpt')
class StudyWorkspaceResearchExcerpts extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get studyId => integer()();

  TextColumn get title => text().withLength(min: 1, max: 300)();

  TextColumn get excerpt => text()();

  /// Name of the book, article, website, commentary, or other source.
  TextColumn get sourceTitle => text()();

  /// Page number, URL, chapter, section, or other source locator.
  TextColumn get sourceReference => text().nullable()();

  /// Optional author or publisher.
  TextColumn get author => text().nullable()();

  /// Optional Bible reference associated with the research.
  TextColumn get bibleReference => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
