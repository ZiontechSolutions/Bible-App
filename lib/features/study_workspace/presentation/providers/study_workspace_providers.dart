import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/features/study_workspace/data/repositories/study_workspace_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/database_providers.dart';

/// Provides the DAO-backed study workspace repository.
final studyWorkspaceRepositoryProvider = Provider<StudyWorkspaceRepository>((
  ref,
) {
  final database = ref.watch(appDatabaseProvider);
  return StudyWorkspaceRepository(database.studyWorkspaceDao);
});

/// Watches all named studies.
///
/// The stream updates automatically when studies are created, renamed,
/// or deleted.
final studyWorkspacesProvider = StreamProvider<List<StudyWorkspace>>((ref) {
  final repository = ref.watch(studyWorkspaceRepositoryProvider);
  return repository.watchAllStudies();
});

/// Provides one study by its ID.
final studyWorkspaceProvider = StreamProvider.family<StudyWorkspace?, int>((
  ref,
  studyId,
) {
  final repository = ref.watch(studyWorkspaceRepositoryProvider);
  return repository.watchStudyById(studyId);
});

/// Watches Bible verses collected in a study.
final studyWorkspaceVersesProvider =
    StreamProvider.family<List<StudyWorkspaceVerse>, int>((ref, studyId) {
      final repository = ref.watch(studyWorkspaceRepositoryProvider);
      return repository.watchStudyVerses(studyId);
    });

/// Watches observations belonging to a study.
final studyWorkspaceObservationsProvider =
    StreamProvider.family<List<StudyWorkspaceObservation>, int>((ref, studyId) {
      final repository = ref.watch(studyWorkspaceRepositoryProvider);
      return repository.watchStudyObservations(studyId);
    });

/// Watches research excerpts belonging to a study.
final studyWorkspaceResearchProvider =
    StreamProvider.family<List<StudyWorkspaceResearchExcerpt>, int>((
      ref,
      studyId,
    ) {
      final repository = ref.watch(studyWorkspaceRepositoryProvider);
      return repository.watchStudyResearchExcerpts(studyId);
    });
