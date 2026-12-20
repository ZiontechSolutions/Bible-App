class Highlight {
  const Highlight({
    required this.id,
    required this.versionId,
    required this.bookId,
    required this.chapterId,
    required this.chapterNumber,
    required this.verseNumber,
    required this.startOffset,
    required this.endOffset,
    required this.selectedText,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final int versionId;
  final int bookId;
  final int chapterId;
  final int chapterNumber;
  final int verseNumber;
  final int startOffset;
  final int endOffset;
  final String selectedText;
  final String color;
  final DateTime createdAt;
  final DateTime updatedAt;
}
