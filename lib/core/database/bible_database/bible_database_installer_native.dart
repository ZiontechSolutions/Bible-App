import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> installBibleDatabase() async {
  final applicationDirectory = await getApplicationSupportDirectory();

  final databaseDirectory = Directory(
    p.join(applicationDirectory.path, 'database'),
  );

  if (!await databaseDirectory.exists()) {
    await databaseDirectory.create(recursive: true);
  }

  final databasePath = p.join(databaseDirectory.path, 'bible.db');

  final databaseFile = File(databasePath);

  if (await databaseFile.exists()) {
    return databasePath;
  }

  final byteData = await rootBundle.load('assets/database/bible.db');

  final bytes = byteData.buffer.asUint8List(
    byteData.offsetInBytes,
    byteData.lengthInBytes,
  );

  await databaseFile.writeAsBytes(bytes, flush: true);

  return databasePath;
}
