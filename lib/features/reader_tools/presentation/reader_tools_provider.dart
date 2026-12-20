import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/providers/database_providers.dart';
import '../data/reader_tools_store.dart';
import '../../settings/presentation/providers/settings_providers.dart';

final readerToolsStoreProvider = Provider<ReaderToolsStore>(
  (ref) => ReaderToolsStore(ref.watch(appDatabaseProvider)),
);
final readingHistoryProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(readerToolsStoreProvider).history(),
);
final studyCollectionsProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(readerToolsStoreProvider).collections(),
);

class ReaderSearchContext {
  const ReaderSearchContext(this.query, this.matches, this.index);
  final String query;
  final List<({int version, int book, int chapter, int verse})> matches;
  final int index;
}

final readerSearchContextProvider = StateProvider<ReaderSearchContext?>(
  (ref) => null,
);
final narrationVerseProvider =
    StateProvider<({int version, int book, int chapter, int verse})?>(
      (ref) => null,
    );
final readingRulerProvider = Provider<bool>(
  (ref) => ref.watch(
    appSettingsProvider.select(
      (settings) => settings.value?['reading_ruler'] == 'true',
    ),
  ),
);
