import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/features/bible/presentation/providers/bible_reader_state.dart';
import 'package:bible_app/features/bible/presentation/providers/bible_selection.dart';

void main() {
  group('BibleReaderState', () {
    const selection = BibleSelection(versionId: 1, bookId: 1, chapterNumber: 1);

    test('creates initial reader state', () {
      const state = BibleReaderState(
        selection: selection,
        canGoPrevious: false,
        canGoNext: true,
      );

      expect(state.selection.versionId, 1);
      expect(state.selection.bookId, 1);
      expect(state.selection.chapterNumber, 1);
      expect(state.canGoPrevious, isFalse);
      expect(state.canGoNext, isTrue);
    });

    test('copyWith changes navigation state', () {
      const state = BibleReaderState(
        selection: selection,
        canGoPrevious: false,
        canGoNext: true,
      );

      final updated = state.copyWith(canGoPrevious: true, canGoNext: false);

      expect(updated.selection, selection);
      expect(updated.canGoPrevious, isTrue);
      expect(updated.canGoNext, isFalse);
    });

    test('copyWith can change selection', () {
      const state = BibleReaderState(
        selection: selection,
        canGoPrevious: false,
        canGoNext: true,
      );

      final updated = state.copyWith(
        selection: selection.copyWith(bookId: 2, chapterNumber: 3),
      );

      expect(updated.selection.bookId, 2);
      expect(updated.selection.chapterNumber, 3);
      expect(updated.canGoPrevious, isFalse);
      expect(updated.canGoNext, isTrue);
    });
  });
}
