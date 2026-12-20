import 'package:drift/drift.dart';

@TableIndex(
  name: 'verse_comments_reference_index',
  columns: {#versionId, #bookId, #chapterNumber, #verseNumber},
)
class VerseComments extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get versionId => integer()();

  IntColumn get bookId => integer()();

  IntColumn get chapterId => integer()();

  IntColumn get chapterNumber => integer()();

  IntColumn get verseNumber => integer()();

  TextColumn get content => text()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(
  name: 'chapter_comments_reference_index',
  columns: {#versionId, #bookId, #chapterNumber},
)
class ChapterComments extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get versionId => integer()();

  IntColumn get bookId => integer()();

  IntColumn get chapterId => integer()();

  IntColumn get chapterNumber => integer()();

  TextColumn get content => text()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(
  name: 'notes_reference_index',
  columns: {#versionId, #bookId, #chapterNumber, #verseNumber},
)
class Notes extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get title => text()();

  TextColumn get content => text()();

  IntColumn get versionId => integer().nullable()();

  IntColumn get bookId => integer().nullable()();

  IntColumn get chapterId => integer().nullable()();

  IntColumn get chapterNumber => integer().nullable()();

  IntColumn get verseNumber => integer().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
