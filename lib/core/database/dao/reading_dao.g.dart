// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reading_dao.dart';

// ignore_for_file: type=lint
mixin _$ReadingDaoMixin on DatabaseAccessor<AppDatabase> {
  $ReadingProgressTable get readingProgress => attachedDatabase.readingProgress;
  $ReadingPlansTable get readingPlans => attachedDatabase.readingPlans;
  $ReadingPlanItemsTable get readingPlanItems =>
      attachedDatabase.readingPlanItems;
  ReadingDaoManager get managers => ReadingDaoManager(this);
}

class ReadingDaoManager {
  final _$ReadingDaoMixin _db;
  ReadingDaoManager(this._db);
  $$ReadingProgressTableTableManager get readingProgress =>
      $$ReadingProgressTableTableManager(
        _db.attachedDatabase,
        _db.readingProgress,
      );
  $$ReadingPlansTableTableManager get readingPlans =>
      $$ReadingPlansTableTableManager(_db.attachedDatabase, _db.readingPlans);
  $$ReadingPlanItemsTableTableManager get readingPlanItems =>
      $$ReadingPlanItemsTableTableManager(
        _db.attachedDatabase,
        _db.readingPlanItems,
      );
}
