class BibleBook {
  const BibleBook({
    required this.id,
    required this.canonicalNumber,
    required this.englishName,
    required this.swahiliName,
    required this.testament,
  });

  final int id;
  final int canonicalNumber;
  final String englishName;
  final String swahiliName;
  final String testament;

  bool get isOldTestament => testament == 'OT';

  bool get isNewTestament => testament == 'NT';

  @override
  String toString() {
    return 'BibleBook('
        'id: $id, '
        'canonicalNumber: $canonicalNumber, '
        'englishName: $englishName, '
        'swahiliName: $swahiliName, '
        'testament: $testament'
        ')';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BibleBook &&
            other.id == id &&
            other.canonicalNumber == canonicalNumber &&
            other.englishName == englishName &&
            other.swahiliName == swahiliName &&
            other.testament == testament;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      canonicalNumber,
      englishName,
      swahiliName,
      testament,
    );
  }
}
