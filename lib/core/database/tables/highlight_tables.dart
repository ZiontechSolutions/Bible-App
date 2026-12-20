import 'package:drift/drift.dart';

@TableIndex(
  name: 'highlights_reference_index',
  columns: {#versionId, #bookId, #chapterNumber, #verseNumber},
)
class Highlights extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get versionId => integer()();

  IntColumn get bookId => integer()();

  IntColumn get chapterId => integer()();

  IntColumn get chapterNumber => integer()();

  IntColumn get verseNumber => integer()();

  IntColumn get startOffset => integer()();

  IntColumn get endOffset => integer()();

  TextColumn get selectedText => text()();

  TextColumn get color => text()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
