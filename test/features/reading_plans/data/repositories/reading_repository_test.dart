import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/features/reading_plans/data/repositories/reading_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late ReadingRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = ReadingRepository(database.readingDao);
  });

  tearDown(() async {
    await database.close();
  });

  test('reading progress is mapped to domain model', () async {
    await repository.saveProgress(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 5,
    );

    final result = await repository.getProgress(1);

    expect(result, isNotNull);
    expect(result!.versionId, 1);
    expect(result.bookId, 1);
    expect(result.chapterId, 1);
    expect(result.chapterNumber, 1);
    expect(result.verseNumber, 5);
  });

  test('reading progress can be updated', () async {
    await repository.saveProgress(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 5,
    );

    await repository.saveProgress(
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: 20,
    );

    final result = await repository.getProgress(1);

    expect(result!.verseNumber, 20);
  });

  test('reading plan is mapped to domain model', () async {
    final id = await repository.addPlan(
      name: 'Bible in One Year',
      description: 'Read the Bible through the year',
      isActive: true,
    );

    final result = await repository.getPlan(id);

    expect(result, isNotNull);
    expect(result!.id, id);
    expect(result.name, 'Bible in One Year');
    expect(result.description, 'Read the Bible through the year');
    expect(result.isActive, isTrue);
  });

  test('reading plan can be updated', () async {
    final id = await repository.addPlan(name: 'Original Plan');

    await repository.updatePlan(
      id: id,
      name: 'Updated Plan',
      description: 'Updated description',
      isActive: true,
    );

    final result = await repository.getPlan(id);

    expect(result!.name, 'Updated Plan');
    expect(result.description, 'Updated description');
    expect(result.isActive, isTrue);
  });

  test('reading plan item is mapped to domain model', () async {
    final planId = await repository.addPlan(name: 'Genesis Plan');

    final itemId = await repository.addPlanItem(
      readingPlanId: planId,
      dayNumber: 1,
      title: 'Creation',
      bookId: 1,
      startChapter: 1,
      startVerse: 1,
      endChapter: 1,
      endVerse: 31,
    );

    final results = await repository.getPlanItems(planId);

    expect(results, hasLength(1));
    expect(results.first.id, itemId);
    expect(results.first.readingPlanId, planId);
    expect(results.first.dayNumber, 1);
    expect(results.first.title, 'Creation');
    expect(results.first.bookId, 1);
    expect(results.first.startChapter, 1);
    expect(results.first.startVerse, 1);
    expect(results.first.endChapter, 1);
    expect(results.first.endVerse, 31);
    expect(results.first.completed, isFalse);
  });

  test('plan item completion can be changed', () async {
    final planId = await repository.addPlan(name: 'Test Plan');

    final itemId = await repository.addPlanItem(
      readingPlanId: planId,
      dayNumber: 1,
      bookId: 1,
      startChapter: 1,
      endChapter: 1,
    );

    await repository.setPlanItemCompleted(id: itemId, completed: true);

    final results = await repository.getPlanItems(planId);

    expect(results.first.completed, isTrue);
  });

  test('deleting a plan removes its plan items', () async {
    final planId = await repository.addPlan(name: 'Temporary Plan');

    await repository.addPlanItem(
      readingPlanId: planId,
      dayNumber: 1,
      bookId: 1,
      startChapter: 1,
      endChapter: 1,
    );

    await repository.deletePlan(planId);

    expect(await repository.getPlan(planId), isNull);
    expect(await repository.getPlanItems(planId), isEmpty);
  });
}
