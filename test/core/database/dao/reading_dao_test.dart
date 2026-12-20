import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('saves and updates reading progress', () async {
    await database.readingDao.saveProgress(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 1,
    );

    var progress = await database.readingDao.getProgress(1);

    expect(progress, isNotNull);
    expect(progress!.chapterNumber, 1);
    expect(progress.verseNumber, 1);

    await database.readingDao.saveProgress(
      versionId: 1,
      bookId: 1,
      chapterId: 2,
      chapterNumber: 2,
      verseNumber: 5,
    );

    progress = await database.readingDao.getProgress(1);

    expect(progress, isNotNull);
    expect(progress!.chapterNumber, 2);
    expect(progress.verseNumber, 5);
  });

  test('creates and retrieves reading plan', () async {
    final planId = await database.readingDao.addPlan(
      name: 'Bible in One Year',
      description: 'Read through the Bible',
      isActive: true,
    );

    final plan = await database.readingDao.getPlan(planId);

    expect(plan, isNotNull);
    expect(plan!.name, 'Bible in One Year');
    expect(plan.isActive, isTrue);
  });

  test('adds and retrieves reading plan items', () async {
    final planId = await database.readingDao.addPlan(name: 'Genesis Plan');

    await database.readingDao.addPlanItem(
      readingPlanId: planId,
      dayNumber: 1,
      title: 'Creation',
      bookId: 1,
      startChapter: 1,
      startVerse: 1,
      endChapter: 1,
      endVerse: 31,
    );

    final items = await database.readingDao.getPlanItems(planId);

    expect(items, hasLength(1));
    expect(items.first.dayNumber, 1);
    expect(items.first.title, 'Creation');
    expect(items.first.completed, isFalse);
  });

  test('marks a reading plan item completed', () async {
    final planId = await database.readingDao.addPlan(name: 'Test Plan');

    final itemId = await database.readingDao.addPlanItem(
      readingPlanId: planId,
      dayNumber: 1,
      bookId: 1,
      startChapter: 1,
      endChapter: 1,
    );

    await database.readingDao.setPlanItemCompleted(id: itemId, completed: true);

    final items = await database.readingDao.getPlanItems(planId);

    expect(items.first.completed, isTrue);
  });

  test('deletes a plan and its items', () async {
    final planId = await database.readingDao.addPlan(name: 'Delete Test');

    await database.readingDao.addPlanItem(
      readingPlanId: planId,
      dayNumber: 1,
      bookId: 1,
      startChapter: 1,
      endChapter: 1,
    );

    await database.readingDao.deletePlan(planId);

    expect(await database.readingDao.getPlan(planId), isNull);

    expect(await database.readingDao.getPlanItems(planId), isEmpty);
  });
}
