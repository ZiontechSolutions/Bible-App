class Note {
  const Note({
    required this.id,
    required this.title,
    required this.content,
    this.versionId,
    this.bookId,
    this.chapterId,
    this.chapterNumber,
    this.verseNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String content;
  final int? versionId;
  final int? bookId;
  final int? chapterId;
  final int? chapterNumber;
  final int? verseNumber;
  final DateTime createdAt;
  final DateTime updatedAt;
}
