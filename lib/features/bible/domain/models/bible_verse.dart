class BibleVerse {
  const BibleVerse({
    required this.id,
    required this.versionId,
    required this.bookId,
    required this.chapterId,
    required this.chapterNumber,
    required this.verseNumber,
    required this.text,
  });

  final int id;
  final int versionId;
  final int bookId;
  final int chapterId;
  final int chapterNumber;
  final int verseNumber;
  final String text;

  @override
  String toString() {
    return 'BibleVerse('
        'id: $id, '
        'versionId: $versionId, '
        'bookId: $bookId, '
        'chapterId: $chapterId, '
        'chapterNumber: $chapterNumber, '
        'verseNumber: $verseNumber, '
        'text: $text'
        ')';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BibleVerse &&
            other.id == id &&
            other.versionId == versionId &&
            other.bookId == bookId &&
            other.chapterId == chapterId &&
            other.chapterNumber == chapterNumber &&
            other.verseNumber == verseNumber &&
            other.text == text;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      versionId,
      bookId,
      chapterId,
      chapterNumber,
      verseNumber,
      text,
    );
  }
}
