class AppSetting {
  const AppSetting({
    required this.id,
    required this.key,
    required this.value,
    required this.valueType,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String key;
  final String value;
  final String valueType;
  final DateTime createdAt;
  final DateTime updatedAt;
}
