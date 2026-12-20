import 'bible_database.dart';
import 'bible_database_factory_native.dart'
    if (dart.library.js_interop) 'bible_database_factory_web.dart';

BibleDatabase createBibleDatabase(String path) {
  return createBibleDatabasePlatform(path);
}
