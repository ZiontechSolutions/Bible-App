import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bible_app/features/bible/domain/models/bible_verse.dart';
import 'package:bible_app/features/bible/presentation/providers/bible_verse_interaction_provider.dart';

void main() {
  BibleVerse createVerse({required int id, required int verseNumber}) {
    return BibleVerse(
      id: id,
      versionId: 1,
      bookId: 1,
      chapterId: 1,
      chapterNumber: 1,
      verseNumber: verseNumber,
      text: 'Test verse $verseNumber',
    );
  }

  test('initial selected verse is null', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(selectedBibleVerseProvider), isNull);
  });

  test('select stores the selected verse', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final verse = createVerse(id: 1, verseNumber: 1);

    container.read(selectedBibleVerseProvider.notifier).select(verse);

    expect(container.read(selectedBibleVerseProvider), verse);
  });

  test('clear removes the selected verse', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final verse = createVerse(id: 1, verseNumber: 1);

    final notifier = container.read(selectedBibleVerseProvider.notifier);

    notifier.select(verse);
    notifier.clear();

    expect(container.read(selectedBibleVerseProvider), isNull);
  });

  test('toggle clears an already selected verse', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final verse = createVerse(id: 1, verseNumber: 1);

    final notifier = container.read(selectedBibleVerseProvider.notifier);

    notifier.toggle(verse);
    expect(container.read(selectedBibleVerseProvider), verse);

    notifier.toggle(verse);

    expect(container.read(selectedBibleVerseProvider), isNull);
  });
}
