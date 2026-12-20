class BibleVersion {
  const BibleVersion({
    required this.id,
    required this.code,
    required this.name,
    required this.language,
    required this.isDefault,
  });

  final int id;
  final String code;
  final String name;
  final String language;
  final bool isDefault;

  @override
  String toString() {
    return 'BibleVersion('
        'id: $id, '
        'code: $code, '
        'name: $name, '
        'language: $language, '
        'isDefault: $isDefault'
        ')';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BibleVersion &&
            other.id == id &&
            other.code == code &&
            other.name == name &&
            other.language == language &&
            other.isDefault == isDefault;
  }

  @override
  int get hashCode {
    return Object.hash(id, code, name, language, isDefault);
  }
}
