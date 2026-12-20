// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notes_dao.dart';

// ignore_for_file: type=lint
mixin _$NotesDaoMixin on DatabaseAccessor<AppDatabase> {
  $VerseCommentsTable get verseComments => attachedDatabase.verseComments;
  $ChapterCommentsTable get chapterComments => attachedDatabase.chapterComments;
  $NotesTable get notes => attachedDatabase.notes;
  NotesDaoManager get managers => NotesDaoManager(this);
}

class NotesDaoManager {
  final _$NotesDaoMixin _db;
  NotesDaoManager(this._db);
  $$VerseCommentsTableTableManager get verseComments =>
      $$VerseCommentsTableTableManager(_db.attachedDatabase, _db.verseComments);
  $$ChapterCommentsTableTableManager get chapterComments =>
      $$ChapterCommentsTableTableManager(
        _db.attachedDatabase,
        _db.chapterComments,
      );
  $$NotesTableTableManager get notes =>
      $$NotesTableTableManager(_db.attachedDatabase, _db.notes);
}
