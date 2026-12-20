import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/features/saved/domain/models/highlight.dart';
import 'package:bible_app/features/saved/presentation/utils/highlight_text.dart';

void main() {
  group('buildHighlightedTextSpan', () {
    const baseStyle = TextStyle(fontSize: 16);

    test('returns plain text when there are no highlights', () {
      final span = buildHighlightedTextSpan(
        text: 'Hello world',
        baseStyle: baseStyle,
        highlights: const [],
      );

      expect(span.text, 'Hello world');
      expect(span.children, isNull);
    });

    test('creates highlighted span for selected range', () {
      final highlight = Highlight(
        id: 1,
        versionId: 1,
        bookId: 1,
        chapterId: 1,
        chapterNumber: 1,
        verseNumber: 1,
        startOffset: 6,
        endOffset: 11,
        selectedText: 'world',
        color: 'yellow',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      final span = buildHighlightedTextSpan(
        text: 'Hello world',
        baseStyle: baseStyle,
        highlights: [highlight],
      );

      expect(span.children, isNotNull);
      expect(span.children!.length, 2);

      final first = span.children![0] as TextSpan;
      final second = span.children![1] as TextSpan;

      expect(first.text, 'Hello ');
      expect(second.text, 'world');

      expect(second.style?.backgroundColor, highlightBackgroundColor('yellow'));
    });

    test('clamps highlight ranges outside text bounds', () {
      final highlight = Highlight(
        id: 1,
        versionId: 1,
        bookId: 1,
        chapterId: 1,
        chapterNumber: 1,
        verseNumber: 1,
        startOffset: -5,
        endOffset: 100,
        selectedText: 'Hello world',
        color: 'green',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      final span = buildHighlightedTextSpan(
        text: 'Hello world',
        baseStyle: baseStyle,
        highlights: [highlight],
      );

      expect(span.children, isNotNull);
      expect(span.children!.length, 1);

      final child = span.children!.first as TextSpan;

      expect(child.text, 'Hello world');
      expect(child.style?.backgroundColor, highlightBackgroundColor('green'));
    });

    test('supports multiple highlights in one verse', () {
      final highlights = [
        Highlight(
          id: 1,
          versionId: 1,
          bookId: 1,
          chapterId: 1,
          chapterNumber: 1,
          verseNumber: 1,
          startOffset: 0,
          endOffset: 5,
          selectedText: 'Hello',
          color: 'yellow',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
        Highlight(
          id: 2,
          versionId: 1,
          bookId: 1,
          chapterId: 1,
          chapterNumber: 1,
          verseNumber: 1,
          startOffset: 6,
          endOffset: 11,
          selectedText: 'world',
          color: 'blue',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ];

      final span = buildHighlightedTextSpan(
        text: 'Hello world',
        baseStyle: baseStyle,
        highlights: highlights,
      );

      expect(span.children, isNotNull);
      expect(span.children!.length, 3);

      final first = span.children![0] as TextSpan;
      final middle = span.children![1] as TextSpan;
      final last = span.children![2] as TextSpan;

      expect(first.text, 'Hello');
      expect(middle.text, ' ');
      expect(last.text, 'world');

      expect(first.style?.backgroundColor, highlightBackgroundColor('yellow'));

      expect(last.style?.backgroundColor, highlightBackgroundColor('blue'));
    });
  });
}
