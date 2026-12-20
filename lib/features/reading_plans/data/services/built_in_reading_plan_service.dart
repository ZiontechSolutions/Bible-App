import '../../../../core/database/bible_database/bible_database_service.dart';
import '../../domain/models/reading_plan.dart';

import 'package:bible_app/features/reading_plans/data/repositories/reading_repository.dart';

/// Definitions for the curated reading plans included with the application.
///
/// The database remains the source of truth for book and chapter metadata.
/// Reading assignments are generated from actual chapters rather than
/// hard-coded chapter counts.
class BuiltInReadingPlanService {
  BuiltInReadingPlanService(this._repository);

  final ReadingRepository _repository;

  static const List<BuiltInPlanDefinition> definitions = [
    BuiltInPlanDefinition(
      name: 'Bible in One Year',
      description: 'Read through all 66 books of the Bible in 365 days.',
      durationDays: 365,
      type: BuiltInPlanType.wholeBible,
    ),
    BuiltInPlanDefinition(
      name: 'New Testament in 90 Days',
      description: 'Read the complete New Testament in 90 days.',
      durationDays: 90,
      type: BuiltInPlanType.newTestament,
    ),
    BuiltInPlanDefinition(
      name: 'New Testament in Six Months',
      description: 'Read the complete New Testament over 180 days.',
      durationDays: 180,
      type: BuiltInPlanType.newTestament,
    ),
    BuiltInPlanDefinition(
      name: 'Psalms and Proverbs',
      description:
          'Read all 150 Psalms and 31 chapters of Proverbs in 181 days.',
      durationDays: 181,
      type: BuiltInPlanType.psalmsAndProverbs,
    ),
  ];

  /// Returns the existing built-in plans, creating missing ones.
  ///
  /// Existing records and completion data are preserved.
  Future<List<ReadingPlan>> ensureBuiltInPlans() async {
    final existingPlans = await _repository.getPlans();
    final result = <ReadingPlan>[];

    for (final definition in definitions) {
      final existing = existingPlans.where(
        (plan) => plan.name == definition.name,
      );

      if (existing.isNotEmpty) {
        result.add(existing.first);
        continue;
      }

      final id = await _repository.addPlan(
        name: definition.name,
        description: definition.description,
      );

      final created = await _repository.getPlan(id);

      if (created == null) {
        throw StateError(
          'The reading plan "${definition.name}" could not be loaded '
          'after creation.',
        );
      }

      result.add(created);
    }

    return result;
  }

  /// Starts a plan, or resumes it without resetting completed days.
  ///
  /// Assignments are generated only if the plan does not already have them.
  Future<ReadingPlan> startOrResumePlan(int planId) async {
    final plan = await _repository.getPlan(planId);

    if (plan == null) {
      throw StateError('Reading plan $planId does not exist.');
    }

    var items = await _repository.getPlanItems(planId);

    if (items.isEmpty) {
      final definition = _definitionFor(plan.name);

      if (definition == null) {
        throw StateError('No built-in schedule is defined for "${plan.name}".');
      }

      final assignments = await _generateAssignments(definition);

      if (assignments.length != definition.durationDays) {
        throw StateError(
          'Invalid schedule for "${plan.name}": expected '
          '${definition.durationDays} days, generated '
          '${assignments.length}.',
        );
      }

      for (var index = 0; index < assignments.length; index++) {
        final assignment = assignments[index];

        await _repository.addPlanItem(
          readingPlanId: planId,
          dayNumber: index + 1,
          title: assignment.title,
          bookId: assignment.bookId,
          startChapter: assignment.startChapter,
          endChapter: assignment.endChapter,
        );
      }

      items = await _repository.getPlanItems(planId);
    }

    final now = DateTime.now();
    final startDate = plan.startDate ?? _dateOnly(now);
    final endDate = startDate.add(Duration(days: _durationFor(plan.name) - 1));

    // Only one plan should be active at a time.
    final plans = await _repository.getPlans();

    for (final other in plans) {
      if (other.id != planId && other.isActive) {
        await _repository.updatePlan(
          id: other.id,
          name: other.name,
          description: other.description,
          startDate: other.startDate,
          endDate: other.endDate,
          isActive: false,
        );
      }
    }

    await _repository.updatePlan(
      id: planId,
      name: plan.name,
      description: plan.description,
      startDate: startDate,
      endDate: endDate,
      isActive: true,
    );

    final refreshed = await _repository.getPlan(planId);

    if (refreshed == null) {
      throw StateError('The reading plan could not be reopened.');
    }

    return refreshed;
  }

  /// Marks a daily assignment complete or incomplete.
  Future<void> setDayCompleted({required int itemId, required bool completed}) {
    return _repository.setPlanItemCompleted(id: itemId, completed: completed);
  }

  /// Computes completion from persisted daily assignments.
  Future<ReadingPlanProgress> getProgress(int planId) async {
    final plan = await _repository.getPlan(planId);

    if (plan == null) {
      throw StateError('Reading plan $planId does not exist.');
    }

    final items = await _repository.getPlanItems(planId);
    final totalDays = items.length;
    final completedDays = items.where((item) => item.completed).length;

    final percentage = totalDays == 0 ? 0.0 : completedDays / totalDays;

    final startDate = plan.startDate == null
        ? null
        : _dateOnly(plan.startDate!);

    final currentDay = startDate == null
        ? 0
        : DateTime.now().difference(startDate).inDays + 1;

    return ReadingPlanProgress(
      planId: planId,
      totalDays: totalDays,
      completedDays: completedDays,
      completionPercentage: percentage,
      currentDay: totalDays == 0 ? 0 : currentDay.clamp(1, totalDays),
      startedDate: startDate,
      expectedCompletionDate: plan.endDate,
    );
  }

  BuiltInPlanDefinition? _definitionFor(String name) {
    for (final definition in definitions) {
      if (definition.name == name) {
        return definition;
      }
    }

    return null;
  }

  int _durationFor(String name) {
    final definition = _definitionFor(name);

    if (definition == null) {
      throw StateError('Unknown built-in plan: $name');
    }

    return definition.durationDays;
  }

  Future<List<_GeneratedAssignment>> _generateAssignments(
    BuiltInPlanDefinition definition,
  ) async {
    final database = BibleDatabaseService.instance.database;

    final rows = switch (definition.type) {
      BuiltInPlanType.wholeBible => await database.query('''
          SELECT
            b.id AS book_id,
            b.canonical_number,
            b.english_name,
            c.chapter_number
          FROM books b
          INNER JOIN chapters c ON c.book_id = b.id
          ORDER BY b.canonical_number, c.chapter_number
        '''),
      BuiltInPlanType.newTestament => await database.query('''
          SELECT
            b.id AS book_id,
            b.canonical_number,
            b.english_name,
            c.chapter_number
          FROM books b
          INNER JOIN chapters c ON c.book_id = b.id
          WHERE b.canonical_number BETWEEN 40 AND 66
          ORDER BY b.canonical_number, c.chapter_number
        '''),
      BuiltInPlanType.psalmsAndProverbs => await database.query('''
          SELECT
            b.id AS book_id,
            b.canonical_number,
            b.english_name,
            c.chapter_number
          FROM books b
          INNER JOIN chapters c ON c.book_id = b.id
          WHERE b.canonical_number IN (19, 20)
          ORDER BY
            CASE b.canonical_number
              WHEN 19 THEN 1
              WHEN 20 THEN 2
            END,
            c.chapter_number
        '''),
    };

    if (rows.isEmpty) {
      throw StateError(
        'No Bible chapters were found for "${definition.name}".',
      );
    }

    final chapters = rows.map((row) {
      return _ChapterReference(
        bookId: row['book_id'] as int,
        bookName: row['english_name'] as String,
        canonicalNumber: row['canonical_number'] as int,
        chapterNumber: row['chapter_number'] as int,
      );
    }).toList();

    if (definition.type == BuiltInPlanType.psalmsAndProverbs) {
      if (chapters.length != definition.durationDays) {
        throw StateError(
          'Psalms and Proverbs should contain '
          '${definition.durationDays} chapters; found ${chapters.length}.',
        );
      }

      return chapters.map((chapter) {
        return _GeneratedAssignment(
          title: '${chapter.bookName} ${chapter.chapterNumber}',
          bookId: chapter.bookId,
          startChapter: chapter.chapterNumber,
          endChapter: chapter.chapterNumber,
        );
      }).toList();
    }

    return _partitionChapters(
      chapters: chapters,
      targetDays: definition.durationDays,
    );
  }

  /// Divides chapters into daily ranges without crossing book boundaries.
  ///
  /// Each book receives at least one day. Remaining days are allocated
  /// proportionally to the number of chapters in each book. This respects
  /// the existing unique (readingPlanId, dayNumber) database constraint.
  List<_GeneratedAssignment> _partitionChapters({
    required List<_ChapterReference> chapters,
    required int targetDays,
  }) {
    final books = <int, List<_ChapterReference>>{};

    for (final chapter in chapters) {
      books.putIfAbsent(chapter.bookId, () => []).add(chapter);
    }

    if (targetDays < books.length) {
      throw StateError('The plan has fewer days than books to cover.');
    }

    final totalChapters = chapters.length;
    final extraDays = targetDays - books.length;

    final allocations = <int, int>{};
    final fractionalRemainders = <int, double>{};

    var allocatedDays = 0;

    for (final entry in books.entries) {
      final exactExtra = totalChapters == 0
          ? 0.0
          : extraDays * entry.value.length / totalChapters;

      final wholeExtra = exactExtra.floor();

      allocations[entry.key] = 1 + wholeExtra;
      fractionalRemainders[entry.key] = exactExtra - wholeExtra;
      allocatedDays += 1 + wholeExtra;
    }

    final remainingDays = targetDays - allocatedDays;

    final remainderOrder = books.keys.toList()
      ..sort((a, b) {
        final remainderComparison = fractionalRemainders[b]!.compareTo(
          fractionalRemainders[a]!,
        );

        if (remainderComparison != 0) {
          return remainderComparison;
        }

        return a.compareTo(b);
      });

    for (var i = 0; i < remainingDays; i++) {
      final bookId = remainderOrder[i];
      allocations[bookId] = allocations[bookId]! + 1;
    }

    final result = <_GeneratedAssignment>[];

    for (final entry in books.entries) {
      final bookChapters = entry.value;
      final daysForBook = allocations[entry.key]!;
      final chapterCount = bookChapters.length;

      for (var day = 0; day < daysForBook; day++) {
        final startIndex = day * chapterCount ~/ daysForBook;
        final endIndex = (day + 1) * chapterCount ~/ daysForBook - 1;

        if (endIndex < startIndex) {
          continue;
        }

        final start = bookChapters[startIndex];
        final end = bookChapters[endIndex];

        result.add(
          _GeneratedAssignment(
            title: start.chapterNumber == end.chapterNumber
                ? '${start.bookName} ${start.chapterNumber}'
                : '${start.bookName} ${start.chapterNumber}–${end.chapterNumber}',
            bookId: start.bookId,
            startChapter: start.chapterNumber,
            endChapter: end.chapterNumber,
          ),
        );
      }
    }

    if (result.length != targetDays) {
      throw StateError(
        'Schedule generation failed: expected $targetDays assignments, '
        'created ${result.length}.',
      );
    }

    return result;
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}

enum BuiltInPlanType { wholeBible, newTestament, psalmsAndProverbs }

class BuiltInPlanDefinition {
  const BuiltInPlanDefinition({
    required this.name,
    required this.description,
    required this.durationDays,
    required this.type,
  });

  final String name;
  final String description;
  final int durationDays;
  final BuiltInPlanType type;
}

class ReadingPlanProgress {
  const ReadingPlanProgress({
    required this.planId,
    required this.totalDays,
    required this.completedDays,
    required this.completionPercentage,
    required this.currentDay,
    required this.startedDate,
    required this.expectedCompletionDate,
  });

  final int planId;
  final int totalDays;
  final int completedDays;

  /// A fraction from 0.0 to 1.0.
  final double completionPercentage;

  /// Day of the plan based on its start date.
  final int currentDay;

  final DateTime? startedDate;
  final DateTime? expectedCompletionDate;
}

class _ChapterReference {
  const _ChapterReference({
    required this.bookId,
    required this.bookName,
    required this.canonicalNumber,
    required this.chapterNumber,
  });

  final int bookId;
  final String bookName;
  final int canonicalNumber;
  final int chapterNumber;
}

class _GeneratedAssignment {
  const _GeneratedAssignment({
    required this.title,
    required this.bookId,
    required this.startChapter,
    required this.endChapter,
  });

  final String title;
  final int bookId;
  final int startChapter;
  final int endChapter;
}
