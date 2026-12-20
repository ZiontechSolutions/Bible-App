import 'bible_selection.dart';

class BibleReaderState {
  const BibleReaderState({
    required this.selection,
    required this.canGoPrevious,
    required this.canGoNext,
  });

  final BibleSelection selection;
  final bool canGoPrevious;
  final bool canGoNext;

  BibleReaderState copyWith({
    BibleSelection? selection,
    bool? canGoPrevious,
    bool? canGoNext,
  }) {
    return BibleReaderState(
      selection: selection ?? this.selection,
      canGoPrevious: canGoPrevious ?? this.canGoPrevious,
      canGoNext: canGoNext ?? this.canGoNext,
    );
  }
}
