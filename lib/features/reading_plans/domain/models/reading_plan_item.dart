class ReadingPlanItem {
  const ReadingPlanItem({
    required this.id,
    required this.readingPlanId,
    required this.dayNumber,
    this.title,
    required this.bookId,
    required this.startChapter,
    this.startVerse,
    required this.endChapter,
    this.endVerse,
    required this.completed,
  });

  final int id;
  final int readingPlanId;
  final int dayNumber;
  final String? title;
  final int bookId;
  final int startChapter;
  final int? startVerse;
  final int endChapter;
  final int? endVerse;
  final bool completed;
}
