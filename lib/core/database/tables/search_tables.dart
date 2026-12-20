import 'package:drift/drift.dart';

@TableIndex(name: 'search_history_created_index', columns: {#createdAt})
class SearchHistory extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get query => text()();

  TextColumn get searchScope => text()();

  TextColumn get versionFilter => text().nullable()();

  IntColumn get bookId => integer().nullable()();

  IntColumn get resultCount => integer().withDefault(const Constant(0))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
