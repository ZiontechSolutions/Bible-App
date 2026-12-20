import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../saved/domain/models/highlight.dart';
import '../../../saved/presentation/providers/saved_providers.dart';
import '../../../saved/presentation/widgets/highlight_color_sheet.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../domain/models/bible_verse.dart';
import '../providers/bible_providers.dart';
import '../../../reader_tools/presentation/reader_tools_provider.dart';
import '../../../reader_tools/presentation/reader_search_navigation.dart';

class SelectableHighlightedVerse extends ConsumerStatefulWidget {
  const SelectableHighlightedVerse({
    super.key,
    required this.verse,
    required this.baseStyle,
    required this.bookName,
    this.label,
    this.showVerseNumber = true,
    this.redLetterRanges = const [],
  });

  final BibleVerse verse;
  final TextStyle baseStyle;
  final String bookName;
  final String? label;
  final bool showVerseNumber;
  final List<(int, int)> redLetterRanges;

  @override
  ConsumerState<SelectableHighlightedVerse> createState() =>
      _SelectableHighlightedVerseState();
}

class _SelectableHighlightedVerseState
    extends ConsumerState<SelectableHighlightedVerse> {
  // ---------------------------------------------------------------------------
  // Constants
  // ---------------------------------------------------------------------------

  static const Color _selectionBlue = Color(0xFF3BA7F2);

  static const Duration _selectionLongPressDuration = kLongPressTimeout;

  static const double _handleWidth = 28;
  static const double _handleHeight = 36;

  // ---------------------------------------------------------------------------
  // Render and overlay references
  // ---------------------------------------------------------------------------

  final GlobalKey _textKey = GlobalKey();

  OverlayEntry? _selectionOverlay;

  OverlayState? _overlayState;

  // ---------------------------------------------------------------------------
  // Pointer state
  // ---------------------------------------------------------------------------

  Timer? _longPressTimer;

  int? _activePointerId;

  Offset? _pointerDownPosition;

  bool _longPressTriggered = false;

  bool _isSelecting = false;

  bool _pointerStartedWithSelection = false;

  // ---------------------------------------------------------------------------
  // Selection state
  // ---------------------------------------------------------------------------

  bool _selectionIsActive = false;

  bool _isProcessingSelection = false;

  int? _selectionStartOffset;

  int? _selectionEndOffset;

  /// The original selection anchor is kept separate from the changing
  /// selection boundaries. This prevents the selection from drifting
  /// unpredictably while the user drags a handle.
  int? _selectionAnchorOffset;

  _SelectionToolbarMode _toolbarMode = _SelectionToolbarMode.actions;
  String _highlightStyle = 'marker';

  // ---------------------------------------------------------------------------
  // Scroll handling
  // ---------------------------------------------------------------------------

  ScrollPosition? _scrollPosition;

  bool _scrollListenerAttached = false;

  double? _lastScrollPixels;

  // ---------------------------------------------------------------------------
  // Effective settings
  // ---------------------------------------------------------------------------

  bool get _showVerseNumber {
    return widget.showVerseNumber && ref.read(showVerseNumbersProvider);
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attachToNearestScrollable();
    // The nearest Scrollable may not be mounted during the first dependency
    // pass. Retry after layout so selection overlays always follow the actual
    // reader scroll position.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _attachToNearestScrollable();
    });
  }

  @override
  void didUpdateWidget(covariant SelectableHighlightedVerse oldWidget) {
    super.didUpdateWidget(oldWidget);

    final verseChanged =
        oldWidget.verse.versionId != widget.verse.versionId ||
        oldWidget.verse.bookId != widget.verse.bookId ||
        oldWidget.verse.chapterId != widget.verse.chapterId ||
        oldWidget.verse.chapterNumber != widget.verse.chapterNumber ||
        oldWidget.verse.verseNumber != widget.verse.verseNumber ||
        oldWidget.verse.text != widget.verse.text;

    final bookChanged = oldWidget.bookName != widget.bookName;

    final labelChanged = oldWidget.label != widget.label;

    final verseNumberVisibilityChanged =
        oldWidget.showVerseNumber != widget.showVerseNumber;

    if (verseChanged ||
        bookChanged ||
        labelChanged ||
        verseNumberVisibilityChanged) {
      _resetSelectionState();
    }
  }

  @override
  void dispose() {
    _cancelLongPressTimer();

    _detachFromScrollable();

    _removeSelectionOverlay();

    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Scroll listener
  // ---------------------------------------------------------------------------

  void _attachToNearestScrollable() {
    final position = Scrollable.maybeOf(context)?.position;

    if (identical(position, _scrollPosition)) {
      return;
    }

    _detachFromScrollable();

    if (position == null) {
      return;
    }

    _scrollPosition = position;

    _lastScrollPixels = position.pixels;
    position.isScrollingNotifier.addListener(_handleScrollChanged);
    position.addListener(_handleScrollPixelsChanged);
    _scrollListenerAttached = true;
  }

  void _detachFromScrollable() {
    final position = _scrollPosition;

    if (position != null && _scrollListenerAttached) {
      position.isScrollingNotifier.removeListener(_handleScrollChanged);
      position.removeListener(_handleScrollPixelsChanged);
    }

    _scrollPosition = null;
    _scrollListenerAttached = false;
    _lastScrollPixels = null;
  }

  void _handleScrollChanged() {
    final position = _scrollPosition;

    if (position == null) {
      return;
    }

    if (position.isScrollingNotifier.value) {
      // A selection overlay uses screen coordinates. Keeping it visible
      // while its underlying paragraph moves would detach the handles
      // from the selected text.
      _resetSelectionState();
    }
  }

  /// Cancel the floating selection UI on the very first scroll-pixel change.
  /// This prevents a toolbar/handle overlay from remaining at stale screen
  /// coordinates while its verse is moving underneath it.
  void _handleScrollPixelsChanged() {
    final position = _scrollPosition;
    if (position == null) return;
    final pixels = position.pixels;
    final previous = _lastScrollPixels;
    _lastScrollPixels = pixels;
    if (previous != null &&
        (pixels - previous).abs() > 0.01 &&
        _selectionIsActive) {
      _resetSelectionState();
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final reference = BibleSpecificVerseReference(
      versionId: widget.verse.versionId,
      bookId: widget.verse.bookId,
      chapterNumber: widget.verse.chapterNumber,
      verseNumber: widget.verse.verseNumber,
    );

    final fontFamily = ref.watch(scriptureFontFamilyProvider);

    final fontSize = ref.watch(scriptureFontSizeProvider);

    final showVerseNumbers = ref.watch(showVerseNumbersProvider);

    final effectiveStyle = widget.baseStyle.copyWith(
      fontFamily: fontFamily,
      fontSize: fontSize,
    );

    final effectiveShowVerseNumber = widget.showVerseNumber && showVerseNumbers;

    final highlightsAsync = ref.watch(bibleVerseHighlightsProvider(reference));

    return highlightsAsync.when(
      loading: () => _buildVerse(
        const <Highlight>[],
        baseStyle: effectiveStyle,
        showVerseNumber: effectiveShowVerseNumber,
      ),
      error: (_, _) => _buildVerse(
        const <Highlight>[],
        baseStyle: effectiveStyle,
        showVerseNumber: effectiveShowVerseNumber,
      ),
      data: (highlights) => _buildVerse(
        highlights,
        baseStyle: effectiveStyle,
        showVerseNumber: effectiveShowVerseNumber,
      ),
    );
  }

  Widget _buildVerse(
    List<Highlight> highlights, {
    required TextStyle baseStyle,
    required bool showVerseNumber,
  }) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _handlePointerDown,
      onPointerMove: _handlePointerMove,
      onPointerUp: _handlePointerUp,
      onPointerCancel: _handlePointerCancel,
      child: RichText(
        key: _textKey,
        textScaler: MediaQuery.textScalerOf(context),
        text: _buildRootTextSpan(
          highlights,
          baseStyle: baseStyle,
          showVerseNumber: showVerseNumber,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Root text span
  // ---------------------------------------------------------------------------

  TextSpan _buildRootTextSpan(
    List<Highlight> highlights, {
    required TextStyle baseStyle,
    required bool showVerseNumber,
  }) {
    final children = <InlineSpan>[];

    if (showVerseNumber) {
      children.add(
        TextSpan(
          text: '${widget.verse.verseNumber} ',
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
      );
    }

    if (widget.label != null) {
      children.add(
        TextSpan(
          text: '[${widget.label}] ',
          style: baseStyle.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      );
    }

    children.add(_buildScriptureSpan(highlights, baseStyle: baseStyle));

    return TextSpan(style: baseStyle, children: children);
  }

  // ---------------------------------------------------------------------------
  // Persistent and temporary highlight renderer
  // ---------------------------------------------------------------------------

  TextSpan _buildScriptureSpan(
    List<Highlight> highlights, {
    required TextStyle baseStyle,
  }) {
    final text = widget.verse.text;
    final search = ref.watch(readerSearchContextProvider);
    final searchRanges = search == null
        ? const <(int, int)>[]
        : readerSearchRanges(text, search.query);
    final spoken = ref.watch(narrationVerseProvider);
    final verse = widget.verse;
    final isSpoken =
        spoken != null &&
        spoken.version == verse.versionId &&
        spoken.book == verse.bookId &&
        spoken.chapter == verse.chapterNumber &&
        spoken.verse == verse.verseNumber;

    final redLetterEnabled =
        widget.redLetterRanges.isNotEmpty && ref.watch(redLetterModeProvider);
    final redLetterColor = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFFF8A80)
        : const Color(0xFFB3261E);

    if (text.isEmpty) {
      return const TextSpan();
    }

    final validHighlights = <_ValidHighlight>[];

    for (final highlight in highlights) {
      final start = _clampOffset(highlight.startOffset);

      final end = _clampOffset(highlight.endOffset);

      if (start >= end) {
        continue;
      }

      final parts = highlight.color.split('|');
      final styleName = parts.length > 1 ? parts.first : 'marker';
      final colorName = parts.length > 1 ? parts.last : parts.first;
      final color =
          HighlightColorSheet.colors[colorName] ?? const Color(0xFFFFFF00);

      validHighlights.add(
        _ValidHighlight(start: start, end: end, color: color, style: styleName),
      );
    }

    validHighlights.sort((a, b) {
      final comparison = a.start.compareTo(b.start);

      if (comparison != 0) {
        return comparison;
      }

      return a.end.compareTo(b.end);
    });

    final boundaries = <int>{0, text.length};
    for (final range in searchRanges) {
      boundaries
        ..add(range.$1)
        ..add(range.$2);
    }

    for (final highlight in validHighlights) {
      boundaries
        ..add(highlight.start)
        ..add(highlight.end);
    }

    final selectionStart = _selectionStartOffset;

    final selectionEnd = _selectionEndOffset;

    if (_selectionIsActive &&
        selectionStart != null &&
        selectionEnd != null &&
        selectionStart < selectionEnd) {
      boundaries
        ..add(selectionStart)
        ..add(selectionEnd);
    }

    if (redLetterEnabled) {
      for (final range in widget.redLetterRanges) {
        boundaries
          ..add(_clampOffset(range.$1))
          ..add(_clampOffset(range.$2));
      }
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

      var style = baseStyle;
      if (isSpoken) {
        style = style.copyWith(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        );
      }

      if (redLetterEnabled &&
          widget.redLetterRanges.any(
            (range) => start >= range.$1 && start < range.$2,
          )) {
        style = style.copyWith(color: redLetterColor);
      }

      // Apply an existing saved highlight.
      _ValidHighlight? persistedHighlight;

      for (final highlight in validHighlights) {
        if (start >= highlight.start && start < highlight.end) {
          persistedHighlight = highlight;
          break;
        }
      }

      if (persistedHighlight != null) {
        switch (persistedHighlight.style) {
          case 'underline':
            style = style.copyWith(
              decoration: TextDecoration.underline,
              decorationColor: persistedHighlight.color,
              decorationThickness: 2,
            );
          case 'wavy':
            style = style.copyWith(
              decoration: TextDecoration.underline,
              decorationColor: persistedHighlight.color,
              decorationStyle: TextDecorationStyle.wavy,
              decorationThickness: 2,
            );
          case 'strike':
            style = style.copyWith(
              decoration: TextDecoration.lineThrough,
              decorationColor: persistedHighlight.color,
              decorationThickness: 2,
            );
          default:
            style = style.copyWith(
              backgroundColor: persistedHighlight.color.withValues(alpha: 0.38),
            );
        }
      }

      if (searchRanges.any((r) => start >= r.$1 && start < r.$2)) {
        final colors = Theme.of(context).colorScheme;
        style = style.copyWith(
          backgroundColor: colors.tertiaryContainer,
          color: colors.onTertiaryContainer,
          fontWeight: FontWeight.w700,
        );
      }
      // The temporary selection takes visual precedence.
      final selected =
          _selectionIsActive &&
          selectionStart != null &&
          selectionEnd != null &&
          start >= selectionStart &&
          start < selectionEnd;

      if (selected) {
        style = style.copyWith(
          backgroundColor: _selectionBlue.withValues(alpha: 0.38),
        );
      }

      spans.add(TextSpan(text: segment, style: style));
    }

    return TextSpan(style: baseStyle, children: spans);
  }

  int _clampOffset(int value) {
    if (value < 0) {
      return 0;
    }

    if (value > widget.verse.text.length) {
      return widget.verse.text.length;
    }

    return value;
  }

  // ---------------------------------------------------------------------------
  // Pointer handling
  // ---------------------------------------------------------------------------

  void _handlePointerDown(PointerDownEvent event) {
    if (_isProcessingSelection) {
      return;
    }

    _cancelLongPressTimer();

    _activePointerId = event.pointer;

    _pointerDownPosition = event.localPosition;

    _pointerStartedWithSelection = _selectionIsActive;

    _longPressTriggered = false;

    _isSelecting = false;

    _longPressTimer = Timer(_selectionLongPressDuration, () {
      if (!mounted) {
        return;
      }

      if (_activePointerId != event.pointer) {
        return;
      }

      _activateLongPress(event.localPosition);
    });
  }

  void _handlePointerMove(PointerMoveEvent event) {
    if (_activePointerId != event.pointer) {
      return;
    }

    final downPosition = _pointerDownPosition;

    if (downPosition == null) {
      return;
    }

    if (!_longPressTriggered) {
      final distance = (event.localPosition - downPosition).distance;

      if (distance > kTouchSlop) {
        _cancelLongPressTimer();
      }

      return;
    }

    if (_isSelecting) {
      _updateSelectionAtPosition(event.localPosition);
    }
  }

  void _handlePointerUp(PointerUpEvent event) {
    if (_activePointerId != event.pointer) {
      return;
    }

    final wasLongPress = _longPressTriggered;

    _cancelLongPressTimer();

    _isSelecting = false;

    if (wasLongPress) {
      _resetPointerState();
      return;
    }

    if (_pointerStartedWithSelection && _selectionIsActive) {
      _clearSelection();
    }

    _resetPointerState();
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (_activePointerId != event.pointer) {
      return;
    }

    _cancelLongPressTimer();

    _isSelecting = false;

    if (!_longPressTriggered &&
        _pointerStartedWithSelection &&
        _selectionIsActive) {
      _clearSelection();
    }

    _resetPointerState();
  }

  void _resetPointerState() {
    _activePointerId = null;

    _pointerDownPosition = null;

    _pointerStartedWithSelection = false;

    _longPressTriggered = false;

    _isSelecting = false;
  }

  void _cancelLongPressTimer() {
    _longPressTimer?.cancel();

    _longPressTimer = null;
  }

  // ---------------------------------------------------------------------------
  // Long-press activation
  // ---------------------------------------------------------------------------

  void _activateLongPress(Offset localPosition) {
    if (!mounted || _isProcessingSelection) {
      return;
    }

    final paragraph = _paragraph;

    if (paragraph == null) {
      return;
    }

    final scriptureOffset = _scriptureOffsetAtPosition(
      paragraph,
      localPosition,
    );

    if (scriptureOffset == null) {
      return;
    }

    final wordRange = _wordRangeAtOffset(paragraph, scriptureOffset);

    if (wordRange == null) {
      return;
    }

    _longPressTriggered = true;

    _isSelecting = true;

    _selectionStartOffset = wordRange.start;

    _selectionEndOffset = wordRange.end;

    _selectionAnchorOffset = wordRange.start;

    _selectionIsActive = true;

    _toolbarMode = _SelectionToolbarMode.actions;

    _refreshSelectionUi();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_selectionIsActive) {
        return;
      }

      if (_selectionOverlay == null) {
        _showSelectionOverlay();
      } else {
        _markSelectionOverlayNeedsBuild();
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Selection update
  // ---------------------------------------------------------------------------

  void _updateSelectionAtPosition(Offset localPosition) {
    final paragraph = _paragraph;

    final anchor = _selectionAnchorOffset;

    if (paragraph == null || anchor == null) {
      return;
    }

    final scriptureOffset = _scriptureOffsetAtPosition(
      paragraph,
      localPosition,
    );

    if (scriptureOffset == null) {
      return;
    }

    final wordRange = _wordRangeAtOffset(paragraph, scriptureOffset);

    if (wordRange == null) {
      return;
    }

    _setSelectionFromAnchor(anchor: anchor, wordRange: wordRange);
  }

  void _setSelectionFromAnchor({
    required int anchor,
    required _WordRange wordRange,
  }) {
    final newStart = wordRange.start < anchor ? wordRange.start : anchor;

    final newEnd = wordRange.end > anchor ? wordRange.end : anchor;

    final safeStart = _clampOffset(newStart);

    final safeEnd = _clampOffset(newEnd);

    if (safeStart >= safeEnd) {
      return;
    }

    if (_selectionStartOffset == safeStart && _selectionEndOffset == safeEnd) {
      return;
    }

    _selectionStartOffset = safeStart;

    _selectionEndOffset = safeEnd;

    _selectionIsActive = true;

    _refreshSelectionUi();
  }

  // ---------------------------------------------------------------------------
  // Paragraph access
  // ---------------------------------------------------------------------------

  RenderParagraph? get _paragraph {
    final renderObject = _textKey.currentContext?.findRenderObject();

    if (renderObject is RenderParagraph) {
      return renderObject;
    }

    return null;
  }

  // ---------------------------------------------------------------------------
  // Text position calculation
  // ---------------------------------------------------------------------------

  int? _scriptureOffsetAtPosition(RenderParagraph paragraph, Offset position) {
    final fullText = paragraph.text.toPlainText();

    if (fullText.isEmpty) {
      return null;
    }

    final textPosition = paragraph.getPositionForOffset(position);

    final rawOffset = textPosition.offset;

    final scriptureStart = _scriptureStartOffset();

    final scriptureEnd = scriptureStart + widget.verse.text.length;

    if (rawOffset < scriptureStart || rawOffset > scriptureEnd) {
      return null;
    }

    return _clampOffset(rawOffset - scriptureStart);
  }

  // ---------------------------------------------------------------------------
  // Word boundary calculation
  // ---------------------------------------------------------------------------

  _WordRange? _wordRangeAtOffset(
    RenderParagraph paragraph,
    int scriptureOffset,
  ) {
    final scriptureStart = _scriptureStartOffset();

    final rawOffset = scriptureStart + scriptureOffset;

    final boundary = paragraph.getWordBoundary(
      TextPosition(offset: rawOffset, affinity: TextAffinity.downstream),
    );

    var start = boundary.start - scriptureStart;

    var end = boundary.end - scriptureStart;

    start = _clampOffset(start);

    end = _clampOffset(end);

    if (start >= end) {
      return null;
    }

    final selectedText = widget.verse.text.substring(start, end);

    if (selectedText.trim().isEmpty) {
      return null;
    }

    return _WordRange(start: start, end: end);
  }

  // ---------------------------------------------------------------------------
  // Scripture text offset
  // ---------------------------------------------------------------------------

  int _scriptureStartOffset() {
    var offset = 0;

    if (_showVerseNumber) {
      offset += '${widget.verse.verseNumber} '.length;
    }

    if (widget.label != null) {
      offset += '[${widget.label}] '.length;
    }

    return offset;
  }

  // ---------------------------------------------------------------------------
  // Selection overlay
  // ---------------------------------------------------------------------------

  void _showSelectionOverlay() {
    if (!mounted || !_selectionIsActive) {
      return;
    }

    _removeSelectionOverlay();

    _overlayState = Overlay.of(context, rootOverlay: true);

    _selectionOverlay = OverlayEntry(
      builder: (overlayContext) {
        return _buildSelectionOverlay(overlayContext);
      },
    );

    _overlayState!.insert(_selectionOverlay!);
  }

  Widget _buildSelectionOverlay(BuildContext overlayContext) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final geometry = _selectionGeometry();

        if (geometry == null ||
            !_selectionIsActive ||
            _selectionStartOffset == null ||
            _selectionEndOffset == null) {
          return const SizedBox.shrink();
        }

        final mediaQuery = MediaQuery.of(context);

        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : mediaQuery.size.width;

        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : mediaQuery.size.height;

        final toolbarWidth =
            (_toolbarMode == _SelectionToolbarMode.actions ? 304.0 : 340.0)
                .clamp(200.0, width - 16)
                .toDouble();

        const toolbarHeight = 50.0;

        final selectionCenter = (geometry.start.dx + geometry.end.dx) / 2;

        var toolbarLeft = selectionCenter - toolbarWidth / 2;

        toolbarLeft = toolbarLeft.clamp(
          8.0,
          (width - toolbarWidth - 8.0).clamp(8.0, width),
        );

        var toolbarTop = geometry.top - toolbarHeight - 14;

        final minimumTop = mediaQuery.padding.top + 8;

        if (toolbarTop < minimumTop) {
          toolbarTop = geometry.bottom + 14;
        }

        final maximumTop =
            height - mediaQuery.padding.bottom - toolbarHeight - 8;

        toolbarTop = toolbarTop.clamp(
          minimumTop,
          maximumTop.clamp(minimumTop, height),
        );

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Start handle.
            Positioned(
              left: geometry.start.dx - _handleWidth / 2,
              // The handle tip touches the selected text boundary; its grip
              // extends below the line like the platform text-selection UI.
              top: geometry.start.dy - _handleHeight,
              child: _SelectionHandle(
                onDrag: (tipGlobalPosition) {
                  _updateHandleSelection(
                    isStartHandle: true,
                    globalPosition: tipGlobalPosition,
                  );
                },
              ),
            ),

            // End handle.
            Positioned(
              left: geometry.end.dx - _handleWidth / 2,
              top: geometry.end.dy - _handleHeight,
              child: _SelectionHandle(
                onDrag: (tipGlobalPosition) {
                  _updateHandleSelection(
                    isStartHandle: false,
                    globalPosition: tipGlobalPosition,
                  );
                },
              ),
            ),

            // Selection toolbar.
            Positioned(
              left: toolbarLeft,
              top: toolbarTop,
              child: SizedBox(
                width: toolbarWidth,
                child: _SelectionToolbar(
                  mode: _toolbarMode,
                  onCopy: _copyCurrentSelection,
                  onShare: _shareCurrentSelection,
                  onSelectAll: _selectAll,
                  onHighlight: _openHighlightPalette,
                  onCancel: _clearSelection,
                  onColorSelected: _saveCurrentHighlight,
                  highlightStyle: _highlightStyle,
                  onHighlightStyleSelected: (style) {
                    _highlightStyle = style;
                    _refreshSelectionUi();
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Selection geometry
  // ---------------------------------------------------------------------------

  _SelectionGeometry? _selectionGeometry() {
    final paragraph = _paragraph;

    final start = _selectionStartOffset;

    final end = _selectionEndOffset;

    if (paragraph == null ||
        start == null ||
        end == null ||
        start < 0 ||
        end > widget.verse.text.length ||
        start >= end) {
      return null;
    }

    final overlayRenderObject = _overlayState?.context.findRenderObject();

    if (overlayRenderObject is! RenderBox || !overlayRenderObject.hasSize) {
      return null;
    }

    final scriptureStart = _scriptureStartOffset();

    final rawStart = scriptureStart + start;

    final rawEnd = scriptureStart + end;

    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: rawStart, extentOffset: rawEnd),
    );

    if (boxes.isEmpty) {
      return null;
    }

    // Ask the paragraph for the caret at each exact character boundary.
    // Selection boxes include glyph padding and line height; anchoring to
    // those rectangles made the grips appear detached from the text.
    final startPosition = TextPosition(
      offset: rawStart,
      affinity: TextAffinity.downstream,
    );
    final endPosition = TextPosition(
      offset: rawEnd,
      affinity: TextAffinity.upstream,
    );
    final startCaret = paragraph.getOffsetForCaret(startPosition, Rect.zero);
    final endCaret = paragraph.getOffsetForCaret(endPosition, Rect.zero);
    final startLocal = Offset(
      startCaret.dx,
      startCaret.dy + paragraph.getFullHeightForCaret(startPosition),
    );
    final endLocal = Offset(
      endCaret.dx,
      endCaret.dy + paragraph.getFullHeightForCaret(endPosition),
    );

    // Convert paragraph-local coordinates into global coordinates.
    final startGlobal = paragraph.localToGlobal(startLocal);

    final endGlobal = paragraph.localToGlobal(endLocal);

    // The root overlay may not share the same origin as the paragraph.
    // Convert global positions into root-overlay-local coordinates.
    final startOverlay = overlayRenderObject.globalToLocal(startGlobal);

    final endOverlay = overlayRenderObject.globalToLocal(endGlobal);

    var globalTop = double.infinity;

    var globalBottom = double.negativeInfinity;

    for (final box in boxes) {
      final topGlobal = paragraph.localToGlobal(Offset(0, box.top));

      final bottomGlobal = paragraph.localToGlobal(Offset(0, box.bottom));

      final topOverlay = overlayRenderObject.globalToLocal(topGlobal);

      final bottomOverlay = overlayRenderObject.globalToLocal(bottomGlobal);

      if (topOverlay.dy < globalTop) {
        globalTop = topOverlay.dy;
      }

      if (bottomOverlay.dy > globalBottom) {
        globalBottom = bottomOverlay.dy;
      }
    }

    return _SelectionGeometry(
      start: startOverlay,
      end: endOverlay,
      top: globalTop,
      bottom: globalBottom,
    );
  }

  // ---------------------------------------------------------------------------
  // Handle movement
  // ---------------------------------------------------------------------------

  void _updateHandleSelection({
    required bool isStartHandle,
    required Offset globalPosition,
  }) {
    if (!_selectionIsActive) {
      return;
    }

    final paragraph = _paragraph;

    if (paragraph == null) {
      return;
    }

    final localPosition = paragraph.globalToLocal(globalPosition);

    final scriptureOffset = _scriptureOffsetAtPosition(
      paragraph,
      localPosition,
    );

    if (scriptureOffset == null) {
      return;
    }

    final wordRange = _wordRangeAtOffset(paragraph, scriptureOffset);

    if (wordRange == null) {
      return;
    }

    final currentStart = _selectionStartOffset;

    final currentEnd = _selectionEndOffset;

    if (currentStart == null || currentEnd == null) {
      return;
    }

    if (isStartHandle) {
      // The start handle must remain before the end handle.
      if (wordRange.start >= currentEnd) {
        _selectionStartOffset = currentEnd - 1;
      } else {
        _selectionStartOffset = wordRange.start;
      }
    } else {
      // The end handle must remain after the start handle.
      if (wordRange.end <= currentStart) {
        _selectionEndOffset = currentStart + 1;
      } else {
        _selectionEndOffset = wordRange.end;
      }
    }

    _selectionStartOffset = _clampOffset(_selectionStartOffset!);

    _selectionEndOffset = _clampOffset(_selectionEndOffset!);

    if (_selectionStartOffset! >= _selectionEndOffset!) {
      if (isStartHandle) {
        _selectionStartOffset = _selectionEndOffset! - 1;
      } else {
        _selectionEndOffset = _selectionStartOffset! + 1;
      }
    }

    _selectionIsActive = true;

    _refreshSelectionUi();
  }

  // ---------------------------------------------------------------------------
  // Select all
  // ---------------------------------------------------------------------------

  void _selectAll() {
    if (widget.verse.text.isEmpty) {
      return;
    }

    _selectionStartOffset = 0;

    _selectionEndOffset = widget.verse.text.length;

    _selectionAnchorOffset = 0;

    _selectionIsActive = true;

    _toolbarMode = _SelectionToolbarMode.actions;

    _refreshSelectionUi();
  }

  // ---------------------------------------------------------------------------
  // Copy selection
  // ---------------------------------------------------------------------------

  Future<void> _copyCurrentSelection() async {
    final selectedText = _currentSelectedText;

    if (selectedText == null || selectedText.trim().isEmpty) {
      return;
    }

    final reference =
        '${widget.bookName} '
        '${widget.verse.chapterNumber}:'
        '${widget.verse.verseNumber}';

    final clipboardText = '$reference\n${selectedText.trim()}';

    try {
      await Clipboard.setData(ClipboardData(text: clipboardText));

      if (!mounted) {
        return;
      }

      _clearSelection();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Scripture text and reference copied'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to copy scripture: $error')),
      );
    }
  }

  Future<void> _shareCurrentSelection() async {
    final selectedText = _currentSelectedText;
    if (selectedText == null || selectedText.trim().isEmpty) return;

    final reference =
        '${widget.bookName} '
        '${widget.verse.chapterNumber}:'
        '${widget.verse.verseNumber}';

    await SharePlus.instance.share(
      ShareParams(
        text: '$reference\n${selectedText.trim()}',
        subject: reference,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Highlight palette
  // ---------------------------------------------------------------------------

  void _openHighlightPalette() {
    if (_currentSelectedText == null) {
      return;
    }

    _toolbarMode = _SelectionToolbarMode.colors;
    _highlightStyle = 'marker';

    _selectionIsActive = true;

    _refreshSelectionUi();
  }

  // ---------------------------------------------------------------------------
  // Save highlight
  // ---------------------------------------------------------------------------

  Future<void> _saveCurrentHighlight(String color) async {
    if (_isProcessingSelection) {
      return;
    }

    final selectedText = _currentSelectedText;

    final startOffset = _selectionStartOffset;

    final endOffset = _selectionEndOffset;

    if (selectedText == null ||
        startOffset == null ||
        endOffset == null ||
        selectedText.trim().isEmpty) {
      return;
    }

    _isProcessingSelection = true;

    try {
      final repository = ref.read(savedRepositoryProvider);

      await repository.addHighlight(
        versionId: widget.verse.versionId,
        bookId: widget.verse.bookId,
        chapterId: widget.verse.chapterId,
        chapterNumber: widget.verse.chapterNumber,
        verseNumber: widget.verse.verseNumber,
        startOffset: startOffset,
        endOffset: endOffset,
        selectedText: selectedText.trim(),
        color: color,
      );

      final reference = BibleSpecificVerseReference(
        versionId: widget.verse.versionId,
        bookId: widget.verse.bookId,
        chapterNumber: widget.verse.chapterNumber,
        verseNumber: widget.verse.verseNumber,
      );

      ref.invalidate(bibleVerseHighlightsProvider(reference));

      if (!mounted) {
        return;
      }

      _clearSelection();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Highlighted: "${selectedText.trim()}"'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      _toolbarMode = _SelectionToolbarMode.colors;

      _selectionIsActive = true;

      _refreshSelectionUi();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save highlight: $error')),
      );
    } finally {
      _isProcessingSelection = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Current selected text
  // ---------------------------------------------------------------------------

  String? get _currentSelectedText {
    final start = _selectionStartOffset;

    final end = _selectionEndOffset;

    if (start == null ||
        end == null ||
        start < 0 ||
        end > widget.verse.text.length ||
        start >= end) {
      return null;
    }

    return widget.verse.text.substring(start, end);
  }

  // ---------------------------------------------------------------------------
  // Selection state refresh
  // ---------------------------------------------------------------------------

  void _refreshSelectionUi() {
    if (!mounted) {
      return;
    }

    setState(() {});

    _markSelectionOverlayNeedsBuild();
  }

  void _markSelectionOverlayNeedsBuild() {
    _selectionOverlay?.markNeedsBuild();
  }

  // ---------------------------------------------------------------------------
  // Clear selection
  // ---------------------------------------------------------------------------

  void _clearSelection() {
    _resetSelectionState();
  }

  void _resetSelectionState() {
    _cancelLongPressTimer();

    _selectionStartOffset = null;

    _selectionEndOffset = null;

    _selectionAnchorOffset = null;

    _selectionIsActive = false;

    _isSelecting = false;

    _longPressTriggered = false;

    _toolbarMode = _SelectionToolbarMode.actions;

    _resetPointerState();

    _removeSelectionOverlay();

    if (mounted) {
      setState(() {});
    }
  }

  // ---------------------------------------------------------------------------
  // Remove overlay
  // ---------------------------------------------------------------------------

  void _removeSelectionOverlay() {
    final overlay = _selectionOverlay;

    if (overlay != null) {
      overlay.remove();

      overlay.dispose();

      _selectionOverlay = null;
    }

    _overlayState = null;
  }
}

// =============================================================================
// Selection toolbar mode
// =============================================================================

enum _SelectionToolbarMode { actions, colors }

// =============================================================================
// Selection toolbar
// =============================================================================

class _SelectionToolbar extends StatelessWidget {
  const _SelectionToolbar({
    required this.mode,
    required this.onCopy,
    required this.onShare,
    required this.onSelectAll,
    required this.onHighlight,
    required this.onCancel,
    required this.onColorSelected,
    required this.highlightStyle,
    required this.onHighlightStyleSelected,
  });

  final _SelectionToolbarMode mode;

  final VoidCallback onCopy;

  final VoidCallback onShare;

  final VoidCallback onSelectAll;

  final VoidCallback onHighlight;

  final VoidCallback onCancel;

  final ValueChanged<String> onColorSelected;
  final String highlightStyle;
  final ValueChanged<String> onHighlightStyleSelected;

  @override
  Widget build(BuildContext context) {
    if (mode == _SelectionToolbarMode.colors) {
      return _buildColorToolbar();
    }

    return _buildActionToolbar();
  }

  BoxDecoration _toolbarDecoration() {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFF0B3D91), Color(0xFF3BA7F2)],
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(blurRadius: 14, offset: Offset(0, 5), color: Colors.black45),
      ],
    );
  }

  Widget _buildActionToolbar() {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        height: 50,
        constraints: const BoxConstraints(minWidth: 250),
        decoration: _toolbarDecoration(),
        child: Row(
          children: [
            _ToolbarIconButton(
              icon: Icons.close,
              tooltip: 'Cancel',
              onTap: onCancel,
            ),
            _ToolbarIconButton(
              icon: Icons.share_outlined,
              tooltip: 'Share selection',
              onTap: onShare,
            ),
            _ToolbarTextButton(label: 'Copy', onTap: onCopy),
            _ToolbarTextButton(label: 'Select all', onTap: onSelectAll),
            _ToolbarTextButton(
              label: 'Highlight',
              color: const Color(0xFFFFE082),
              onTap: onHighlight,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorToolbar() {
    return Material(
      color: Colors.transparent,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: _toolbarDecoration(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ToolbarIconButton(
              icon: Icons.arrow_back,
              tooltip: 'Back',
              onTap: onCancel,
            ),
            PopupMenuButton<String>(
              tooltip: 'Highlight style',
              initialValue: highlightStyle,
              onSelected: onHighlightStyleSelected,
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'marker', child: Text('Marker')),
                PopupMenuItem(value: 'underline', child: Text('Underline')),
                PopupMenuItem(value: 'wavy', child: Text('Wavy underline')),
                PopupMenuItem(value: 'strike', child: Text('Strike through')),
              ],
              icon: const Icon(
                Icons.brush_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: HighlightColorSheet.colors.entries.map((entry) {
                    return _HighlightColorToolbarButton(
                      color: entry.value,
                      label: entry.key,
                      onTap: () =>
                          onColorSelected('$highlightStyle|${entry.key}'),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Toolbar text button
// =============================================================================

class _ToolbarTextButton extends StatelessWidget {
  const _ToolbarTextButton({
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  final String label;

  final VoidCallback onTap;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Toolbar icon button
// =============================================================================

class _ToolbarIconButton extends StatelessWidget {
  const _ToolbarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;

  final String tooltip;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      splashRadius: 20,
      icon: Icon(icon, color: Colors.white, size: 21),
    );
  }
}

// =============================================================================
// Highlight colour button
// =============================================================================

class _HighlightColorToolbarButton extends StatelessWidget {
  const _HighlightColorToolbarButton({
    required this.color,
    required this.label,
    required this.onTap,
  });

  final Color color;

  final String label;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          child: Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white70, width: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Selection handle
// =============================================================================

class _SelectionHandle extends StatefulWidget {
  const _SelectionHandle({required this.onDrag});

  final ValueChanged<Offset> onDrag;

  @override
  State<_SelectionHandle> createState() => _SelectionHandleState();
}

class _SelectionHandleState extends State<_SelectionHandle> {
  Offset? _grabOffsetFromTip;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (details) {
        _grabOffsetFromTip =
            details.localPosition -
            Offset(
              _SelectableHighlightedVerseState._handleWidth / 2,
              _SelectableHighlightedVerseState._handleHeight,
            );
      },
      onPanUpdate: (details) {
        // Track the droplet point, not the finger's grab point. This avoids
        // the selection jumping by the height of the handle when dragged.
        widget.onDrag(
          details.globalPosition - (_grabOffsetFromTip ?? Offset.zero),
        );
      },
      onPanEnd: (_) => _grabOffsetFromTip = null,
      onPanCancel: () => _grabOffsetFromTip = null,
      child: const SizedBox(
        width: _SelectableHighlightedVerseState._handleWidth,
        height: _SelectableHighlightedVerseState._handleHeight,
        child: CustomPaint(painter: _SelectionHandlePainter()),
      ),
    );
  }
}

class _SelectionHandlePainter extends CustomPainter {
  const _SelectionHandlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF3BA7F2)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Android's native selection grip is a droplet whose pointed end meets
    // the text boundary and whose round thumb sits above it.
    final center = Offset(size.width / 2, 9);

    canvas.drawCircle(center, 9, paint);

    final path = Path()
      ..moveTo(center.dx - 6, center.dy + 5)
      ..lineTo(center.dx, size.height)
      ..lineTo(center.dx + 6, center.dy + 5)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SelectionHandlePainter oldDelegate) {
    return false;
  }
}

// =============================================================================
// Selection models
// =============================================================================

class _WordRange {
  const _WordRange({required this.start, required this.end});

  final int start;

  final int end;
}

class _ValidHighlight {
  const _ValidHighlight({
    required this.start,
    required this.end,
    required this.color,
    required this.style,
  });

  final int start;

  final int end;

  final Color color;
  final String style;
}

class _SelectionGeometry {
  const _SelectionGeometry({
    required this.start,
    required this.end,
    required this.top,
    required this.bottom,
  });

  final Offset start;

  final Offset end;

  final double top;

  final double bottom;
}
