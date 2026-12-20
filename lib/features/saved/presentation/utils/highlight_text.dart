import 'package:flutter/material.dart';

import '../../domain/models/highlight.dart';
import '../widgets/highlight_color_sheet.dart';

Color highlightBackgroundColor(String color) {
  final baseColor =
      HighlightColorSheet.colors[color] ??
      HighlightColorSheet.colors['yellow']!;

  return baseColor.withValues(alpha: 0.45);
}

TextSpan buildHighlightedTextSpan({
  required String text,
  required TextStyle baseStyle,
  required List<Highlight> highlights,
}) {
  if (text.isEmpty || highlights.isEmpty) {
    return TextSpan(text: text, style: baseStyle);
  }

  final validHighlights = highlights
      .where(
        (highlight) =>
            highlight.startOffset < text.length &&
            highlight.endOffset > 0 &&
            highlight.startOffset < highlight.endOffset,
      )
      .map((highlight) {
        final start = highlight.startOffset.clamp(0, text.length);

        final end = highlight.endOffset.clamp(0, text.length);

        return _NormalizedHighlight(
          start: start,
          end: end,
          color: highlight.color,
        );
      })
      .where((highlight) => highlight.start < highlight.end)
      .toList();

  if (validHighlights.isEmpty) {
    return TextSpan(text: text, style: baseStyle);
  }

  final boundaries = <int>{0, text.length};

  for (final highlight in validHighlights) {
    boundaries
      ..add(highlight.start)
      ..add(highlight.end);
  }

  final sortedBoundaries = boundaries.toList()..sort();

  final spans = <InlineSpan>[];

  for (var index = 0; index < sortedBoundaries.length - 1; index++) {
    final start = sortedBoundaries[index];
    final end = sortedBoundaries[index + 1];

    if (start >= end) {
      continue;
    }

    final segment = text.substring(start, end);

    _NormalizedHighlight? activeHighlight;

    for (final highlight in validHighlights) {
      if (start >= highlight.start && end <= highlight.end) {
        activeHighlight = highlight;
        break;
      }
    }

    if (activeHighlight == null) {
      spans.add(TextSpan(text: segment, style: baseStyle));
    } else {
      spans.add(
        TextSpan(
          text: segment,
          style: baseStyle.copyWith(
            backgroundColor: highlightBackgroundColor(activeHighlight.color),
          ),
        ),
      );
    }
  }

  return TextSpan(children: spans);
}

class _NormalizedHighlight {
  const _NormalizedHighlight({
    required this.start,
    required this.end,
    required this.color,
  });

  final int start;
  final int end;
  final String color;
}
