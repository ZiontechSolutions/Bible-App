import '../../../../core/database/app_database.dart';
import '../../../../core/database/dao/reading_dao.dart';
import '../../domain/models/reading_plan.dart' as domain;
import '../../domain/models/reading_plan_item.dart' as domain;
import '../../domain/models/reading_progress.dart' as domain;

class ReadingRepository {
  ReadingRepository(this._dao);

  final ReadingDao _dao;

  Future<domain.ReadingProgress?> getProgress(int versionId) async {
    final value = await _dao.getProgress(versionId);

    return value == null ? null : _mapProgress(value);
  }

  Stream<domain.ReadingProgress?> watchProgress(int versionId) {
    return _dao
        .watchProgress(versionId)
        .map((value) => value == null ? null : _mapProgress(value));
  }

  Future<void> saveProgress({
    required int versionId,
    required int bookId,
    required int chapterId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    await _dao.saveProgress(
      versionId: versionId,
      bookId: bookId,
      chapterId: chapterId,
      chapterNumber: chapterNumber,
      verseNumber: verseNumber,
    );
  }

  Future<List<domain.ReadingPlan>> getPlans() async {
    final values = await _dao.getAllPlans();
    return values.map(_mapPlan).toList();
  }

  Stream<List<domain.ReadingPlan>> watchPlans() {
    return _dao.watchAllPlans().map(
      (values) => values.map<domain.ReadingPlan>(_mapPlan).toList(),
    );
  }

  Future<domain.ReadingPlan?> getPlan(int id) async {
    final value = await _dao.getPlan(id);
    return value == null ? null : _mapPlan(value);
  }

  Future<int> addPlan({
    required String name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    bool isActive = false,
  }) {
    return _dao.addPlan(
      name: name,
      description: description,
      startDate: startDate,
      endDate: endDate,
      isActive: isActive,
    );
  }

  Future<void> updatePlan({
    required int id,
    required String name,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    required bool isActive,
  }) async {
    await _dao.updatePlan(
      id: id,
      name: name,
      description: description,
      startDate: startDate,
      endDate: endDate,
      isActive: isActive,
    );
  }

  Future<void> deletePlan(int id) async {
    await _dao.deletePlan(id);
  }

  Future<List<domain.ReadingPlanItem>> getPlanItems(int planId) async {
    final values = await _dao.getPlanItems(planId);
    return values.map(_mapPlanItem).toList();
  }

  Stream<List<domain.ReadingPlanItem>> watchPlanItems(int planId) {
    return _dao
        .watchPlanItems(planId)
        .map(
          (values) => values.map<domain.ReadingPlanItem>(_mapPlanItem).toList(),
        );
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
    return _dao.addPlanItem(
      readingPlanId: readingPlanId,
      dayNumber: dayNumber,
      title: title,
      bookId: bookId,
      startChapter: startChapter,
      startVerse: startVerse,
      endChapter: endChapter,
      endVerse: endVerse,
      completed: completed,
    );
  }

  Future<void> setPlanItemCompleted({
    required int id,
    required bool completed,
  }) async {
    await _dao.setPlanItemCompleted(id: id, completed: completed);
  }

  Future<void> deletePlanItem(int id) async {
    await _dao.deletePlanItem(id);
  }

  domain.ReadingProgress _mapProgress(ReadingProgressData value) {
    return domain.ReadingProgress(
      id: value.id,
      versionId: value.versionId,
      bookId: value.bookId,
      chapterId: value.chapterId,
      chapterNumber: value.chapterNumber,
      verseNumber: value.verseNumber,
      updatedAt: value.updatedAt,
    );
  }

  domain.ReadingPlan _mapPlan(ReadingPlan value) {
    return domain.ReadingPlan(
      id: value.id,
      name: value.name,
      description: value.description,
      startDate: value.startDate,
      endDate: value.endDate,
      isActive: value.isActive,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }

  domain.ReadingPlanItem _mapPlanItem(ReadingPlanItem value) {
    return domain.ReadingPlanItem(
      id: value.id,
      readingPlanId: value.readingPlanId,
      dayNumber: value.dayNumber,
      title: value.title,
      bookId: value.bookId,
      startChapter: value.startChapter,
      startVerse: value.startVerse,
      endChapter: value.endChapter,
      endVerse: value.endVerse,
      completed: value.completed,
    );
  }
}
