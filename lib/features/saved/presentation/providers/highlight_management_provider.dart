import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../domain/models/highlight.dart';

final allHighlightsProvider = FutureProvider.autoDispose<List<Highlight>>((
  ref,
) async {
  final repository = ref.watch(savedRepositoryProvider);

  final highlights = await repository.getHighlights();

  return highlights.cast<Highlight>();
});
