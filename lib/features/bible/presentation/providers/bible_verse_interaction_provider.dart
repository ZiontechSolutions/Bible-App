import 'package:flutter_riverpod/legacy.dart';

import '../../domain/models/bible_verse.dart';

/// Verses currently selected for verse-level actions.
///
/// Tapping additional verses adds them to the selection. This supports
/// selecting a passage and sharing or copying it as one reading.
final selectedBibleVerseProvider =
    StateNotifierProvider<SelectedBibleVerseNotifier, List<BibleVerse>>(
      (ref) => SelectedBibleVerseNotifier(),
    );

class SelectedBibleVerseNotifier extends StateNotifier<List<BibleVerse>> {
  SelectedBibleVerseNotifier() : super(const []);

  void select(BibleVerse verse) {
    state = [verse];
  }

  void clear() {
    state = const [];
  }

  void toggle(BibleVerse verse) {
    final selectedIndex = state.indexWhere((item) => item.id == verse.id);
    if (selectedIndex >= 0) {
      state = [
        for (var index = 0; index < state.length; index++)
          if (index != selectedIndex) state[index],
      ];
      return;
    }

    // A multi-verse selection belongs to one translation and one chapter.
    // Starting a selection elsewhere begins a fresh selection.
    final isSamePassage =
        state.isEmpty ||
        state.every(
          (item) =>
              item.versionId == verse.versionId &&
              item.bookId == verse.bookId &&
              item.chapterNumber == verse.chapterNumber,
        );

    state = isSamePassage ? [...state, verse] : [verse];
  }

  bool isSelected(BibleVerse verse) {
    return state.any((item) => item.id == verse.id);
  }
}
