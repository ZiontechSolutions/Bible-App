import 'package:bible_app/core/database/tables/reading_tables.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';

part 'reading_dao.g.dart';

@DriftAccessor(tables: [ReadingProgress, ReadingPlans, ReadingPlanItems])
class ReadingDao extends DatabaseAccessor<AppDatabase> with _$ReadingDaoMixin {
  ReadingDao(super.db);

  // ---------------------------------------------------------------------------
  // Reading progress
  // ---------------------------------------------------------------------------

  Future<ReadingProgressData?> getProgress(int versionId) {
    return (select(
      readingProgress,
    )..where((tbl) => tbl.versionId.equals(versionId))).getSingleOrNull();
  }

  Stream<ReadingProgressData?> watchProgress(int versionId) {
    return (select(
      readingProgress,
    )..where((tbl) => tbl.versionId.equals(versionId))).watchSingleOrNull();
  }

  Future<void> saveProgress({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final existing = await getProgress(versionId);

    if (existing == null) {
      await into(readingProgress).insert(
        ReadingProgressCompanion.insert(
          versionId: versionId,
          bookId: bookId,
          chapterId: chapterId,
          chapterNumber: chapterNumber,
          verseNumber: verseNumber,
        ),
      );
      return;
    }

    await (update(
      readingProgress,
    )..where((tbl) => tbl.id.equals(existing.id))).write(
      ReadingProgressCompanion(
        bookId: Value(bookId),
        chapterId: Value(chapterId),
        chapterNumber: Value(chapterNumber),
        verseNumber: Value(verseNumber),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Reading plans
  // ---------------------------------------------------------------------------

  Future<List<ReadingPlan>> getAllPlans() {
    return (select(
      readingPlans,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])).get();
  }

  Stream<List<ReadingPlan>> watchAllPlans() {
    return (select(
      readingPlans,
    )..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])).watch();
  }

  Future<ReadingPlan?> getPlan(int id) {
    return (select(
      readingPlans,
    )..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  }

  Future<int> addPlan({
    required String name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    bool isActive = false,
  }) {
    return into(readingPlans).insert(
      ReadingPlansCompanion.insert(
        name: name,
        description: Value(description),
        startDate: Value(startDate),
        endDate: Value(endDate),
        isActive: Value(isActive),
      ),
    );
  }

  Future<int> updatePlan({
    required int id,
    required String name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    required bool isActive,
  }) {
    return (update(readingPlans)..where((tbl) => tbl.id.equals(id))).write(
      ReadingPlansCompanion(
        name: Value(name),
        description: Value(description),
        startDate: Value(startDate),
        endDate: Value(endDate),
        isActive: Value(isActive),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<int> deletePlan(int id) {
    return transaction(() async {
      await (delete(
        readingPlanItems,
      )..where((tbl) => tbl.readingPlanId.equals(id))).go();

      return (delete(readingPlans)..where((tbl) => tbl.id.equals(id))).go();
    });
  }

  // ---------------------------------------------------------------------------
  // Reading plan items
  // ---------------------------------------------------------------------------

  Future<List<ReadingPlanItem>> getPlanItems(int planId) {
    return (select(readingPlanItems)
          ..where((tbl) => tbl.readingPlanId.equals(planId))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.dayNumber)]))
        .get();
  }

  Stream<List<ReadingPlanItem>> watchPlanItems(int planId) {
    return (select(readingPlanItems)
          ..where((tbl) => tbl.readingPlanId.equals(planId))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.dayNumber)]))
        .watch();
  }

  Future<int> addPlanItem({
    required int readingPlanId,
    required int dayNumber,
    String? title,
    required int bookId,
    required int startChapter,
    int? startVerse,
    required int endChapter,
    int? endVerse,
    bool completed = false,
  }) {
    return into(readingPlanItems).insert(
      ReadingPlanItemsCompanion.insert(
        readingPlanId: readingPlanId,
        dayNumber: dayNumber,
        title: Value(title),
        bookId: bookId,
        startChapter: startChapter,
        startVerse: Value(startVerse),
        endChapter: endChapter,
        endVerse: Value(endVerse),
        completed: Value(completed),
      ),
    );
  }

  Future<int> setPlanItemCompleted({required int id, required bool completed}) {
    return (update(readingPlanItems)..where((tbl) => tbl.id.equals(id))).write(
      ReadingPlanItemsCompanion(completed: Value(completed)),
    );
  }

  Future<int> deletePlanItem(int id) {
    return (delete(readingPlanItems)..where((tbl) => tbl.id.equals(id))).go();
  }
}
