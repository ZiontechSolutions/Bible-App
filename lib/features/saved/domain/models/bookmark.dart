class Bookmark {
  const Bookmark({
    required this.id,
    required this.versionId,
    required this.bookId,
    required this.chapterId,
    required this.chapterNumber,
    required this.verseNumber,
    this.title,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int versionId;
  final int bookId;
  final int chapterId;
  final int chapterNumber;
  final int verseNumber;
  final String? title;
  final DateTime createdAt;
  final DateTime updatedAt;
}
