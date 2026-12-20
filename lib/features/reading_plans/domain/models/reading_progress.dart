class ReadingProgress {
  const ReadingProgress({
    required this.id,
    required this.versionId,
    required this.bookId,
    required this.chapterId,
    required this.chapterNumber,
    required this.verseNumber,
    required this.updatedAt,
  });

  final int id;
  final int versionId;
  final int bookId;
  final int chapterId;
  final int chapterNumber;
  final int verseNumber;
  final DateTime updatedAt;
}
