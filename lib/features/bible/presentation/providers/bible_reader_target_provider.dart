import 'package:flutter_riverpod/legacy.dart';

import 'bible_reader_target.dart';

final bibleReaderTargetProvider =
    StateNotifierProvider<BibleReaderTargetNotifier, BibleReaderTarget?>(
      (ref) => BibleReaderTargetNotifier(),
    );

class BibleReaderTargetNotifier extends StateNotifier<BibleReaderTarget?> {
  BibleReaderTargetNotifier() : super(null);

  void setTarget(BibleReaderTarget target) {
    state = target;
  }

  void clear() {
    state = null;
  }
}
