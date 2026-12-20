import 'bible_database_installer_native.dart'
    if (dart.library.js_interop) 'bible_database_installer_web.dart';

abstract class BibleDatabaseInstaller {
  static Future<String> install() {
    return installBibleDatabase();
  }
}
