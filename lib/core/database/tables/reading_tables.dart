import 'package:drift/drift.dart';

@TableIndex(
  name: 'reading_progress_version_index',
  columns: {#versionId},
  unique: true,
)
class ReadingProgress extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get versionId => integer()();

  IntColumn get bookId => integer()();

  IntColumn get chapterId => integer()();

  IntColumn get chapterNumber => integer()();

  IntColumn get verseNumber => integer()();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class ReadingPlans extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();

  TextColumn get description => text().nullable()();

  DateTimeColumn get startDate => dateTime().nullable()();

  DateTimeColumn get endDate => dateTime().nullable()();

  BoolColumn get isActive => boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

@TableIndex(
  name: 'reading_plan_items_plan_day_index',
  columns: {#readingPlanId, #dayNumber},
  unique: true,
)
class ReadingPlanItems extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get readingPlanId => integer()();

  IntColumn get dayNumber => integer()();

  TextColumn get title => text().nullable()();

  IntColumn get bookId => integer()();

  IntColumn get startChapter => integer()();

  IntColumn get startVerse => integer().nullable()();

  IntColumn get endChapter => integer()();

  IntColumn get endVerse => integer().nullable()();

  BoolColumn get completed => boolean().withDefault(const Constant(false))();
}
