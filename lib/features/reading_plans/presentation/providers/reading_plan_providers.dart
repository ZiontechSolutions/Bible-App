import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/built_in_reading_plan_service.dart';
import '../../../../core/providers/repository_providers.dart';

/// Provides the built-in reading-plan service.
///
/// The service uses the existing ReadingRepository, preserving the
/// current database and repository architecture.
final builtInReadingPlanServiceProvider = Provider<BuiltInReadingPlanService>((
  ref,
) {
  final repository = ref.watch(readingRepositoryProvider);

  return BuiltInReadingPlanService(repository);
});

/// Provides the available built-in reading-plan definitions.
final builtInReadingPlanDefinitionsProvider =
    Provider<List<BuiltInPlanDefinition>>((ref) {
      return BuiltInReadingPlanService.definitions;
    });
