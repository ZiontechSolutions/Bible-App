abstract class BibleDatabase {
  bool get isOpen;

  Future<void> open();

  Future<void> close();

  Future<List<Map<String, Object?>>> query(
    String sql, [
    List<Object?> parameters = const [],
  ]);

  Future<Map<String, Object?>?> querySingle(
    String sql, [
    List<Object?> parameters = const [],
  ]);
}
