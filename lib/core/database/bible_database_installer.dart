import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class BibleDatabaseInstaller {
  static const String assetPath = 'assets/database/bible.db';
  static const String databaseFileName = 'bible.db';

  Future<String> installIfNeeded() async {
    final directory = await getApplicationDocumentsDirectory();

    final databasePath = p.join(directory.path, databaseFileName);

    final databaseFile = File(databasePath);

    if (await databaseFile.exists()) {
      return databasePath;
    }

    final ByteData data = await rootBundle.load(assetPath);

    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );

    await databaseFile.parent.create(recursive: true);

    await databaseFile.writeAsBytes(bytes, flush: true);

    return databasePath;
  }
}
