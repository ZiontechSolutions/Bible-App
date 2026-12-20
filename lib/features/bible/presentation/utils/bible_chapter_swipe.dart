import 'package:flutter/material.dart';

class BibleChapterSwipe {
  BibleChapterSwipe({required this.onPrevious, required this.onNext});

  final VoidCallback onPrevious;
  final VoidCallback onNext;

  double? _startX;

  void start(DragStartDetails details) {
    _startX = details.globalPosition.dx;
  }

  void update(DragUpdateDetails details) {}

  void end(DragEndDetails details) {
    final startX = _startX;

    if (startX == null) {
      return;
    }

    _startX = null;

    final velocity = details.primaryVelocity ?? 0;

    if (velocity < -250) {
      onNext();
    } else if (velocity > 250) {
      onPrevious();
    }
  }

  void cancel() {
    _startX = null;
  }
}
