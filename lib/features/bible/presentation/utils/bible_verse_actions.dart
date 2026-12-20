import 'package:flutter/services.dart';

import '../../domain/models/bible_verse.dart';

Future<void> copyBibleVerse(
  BibleVerse verse, {
  required String bookName,
}) async {
  final reference = '$bookName ${verse.chapterNumber}:${verse.verseNumber}';

  await Clipboard.setData(ClipboardData(text: '$reference\n${verse.text}'));
}
