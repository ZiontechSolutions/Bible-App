// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'study_workspace_dao.dart';

// ignore_for_file: type=lint
mixin _$StudyWorkspaceDaoMixin on DatabaseAccessor<AppDatabase> {
  $StudyWorkspacesTable get studyWorkspaces => attachedDatabase.studyWorkspaces;
  $StudyWorkspaceVersesTable get studyWorkspaceVerses =>
      attachedDatabase.studyWorkspaceVerses;
  $StudyWorkspaceObservationsTable get studyWorkspaceObservations =>
      attachedDatabase.studyWorkspaceObservations;
  $StudyWorkspaceResearchExcerptsTable get studyWorkspaceResearchExcerpts =>
      attachedDatabase.studyWorkspaceResearchExcerpts;
  StudyWorkspaceDaoManager get managers => StudyWorkspaceDaoManager(this);
}

class StudyWorkspaceDaoManager {
  final _$StudyWorkspaceDaoMixin _db;
  StudyWorkspaceDaoManager(this._db);
  $$StudyWorkspacesTableTableManager get studyWorkspaces =>
      $$StudyWorkspacesTableTableManager(
        _db.attachedDatabase,
        _db.studyWorkspaces,
      );
  $$StudyWorkspaceVersesTableTableManager get studyWorkspaceVerses =>
      $$StudyWorkspaceVersesTableTableManager(
        _db.attachedDatabase,
        _db.studyWorkspaceVerses,
      );
  $$StudyWorkspaceObservationsTableTableManager
  get studyWorkspaceObservations =>
      $$StudyWorkspaceObservationsTableTableManager(
        _db.attachedDatabase,
        _db.studyWorkspaceObservations,
      );
  $$StudyWorkspaceResearchExcerptsTableTableManager
  get studyWorkspaceResearchExcerpts =>
      $$StudyWorkspaceResearchExcerptsTableTableManager(
        _db.attachedDatabase,
        _db.studyWorkspaceResearchExcerpts,
      );
}
