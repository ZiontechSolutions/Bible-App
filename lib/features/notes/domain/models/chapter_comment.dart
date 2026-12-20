class ChapterComment {
  const ChapterComment({
    required this.id,
    required this.versionId,
    required this.bookId,
    required this.chapterId,
    required this.chapterNumber,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int versionId;
  final int bookId;
  final int chapterId;
  final int chapterNumber;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
}
