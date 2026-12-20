import 'package:drift/drift.dart';

class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get versionId => integer()();

  IntColumn get bookId => integer()();

  IntColumn get chapterId => integer()();

  IntColumn get chapterNumber => integer()();

  IntColumn get verseNumber => integer()();

  TextColumn get title => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(
  name: 'favorites_reference_index',
  columns: {#versionId, #bookId, #chapterNumber, #verseNumber},
  unique: true,
)
class Favorites extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get versionId => integer()();

  IntColumn get bookId => integer()();

  IntColumn get chapterId => integer()();

  IntColumn get chapterNumber => integer()();

  IntColumn get verseNumber => integer()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
