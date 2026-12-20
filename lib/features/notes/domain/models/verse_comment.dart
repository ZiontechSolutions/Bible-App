class VerseComment {
  const VerseComment({
    required this.id,
    required this.versionId,
    required this.bookId,
    required this.chapterId,
    required this.chapterNumber,
    required this.verseNumber,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int versionId;
  final int bookId;
  final int chapterId;
  final int chapterNumber;
  final int verseNumber;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
}
