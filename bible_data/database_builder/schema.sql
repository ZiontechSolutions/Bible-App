PRAGMA foreign_keys = ON;

CREATE TABLE bible_versions (
    id INTEGER PRIMARY KEY,
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    language TEXT NOT NULL,
    is_default INTEGER NOT NULL DEFAULT 0 CHECK(is_default IN (0,1))
);

CREATE TABLE books (
    id INTEGER PRIMARY KEY,
    canonical_number INTEGER NOT NULL UNIQUE,
    english_name TEXT NOT NULL UNIQUE,
    swahili_name TEXT NOT NULL UNIQUE,
    testament TEXT NOT NULL CHECK(testament IN ('OT','NT'))
);

CREATE TABLE chapters (
    id INTEGER PRIMARY KEY,
    book_id INTEGER NOT NULL REFERENCES books(id) ON DELETE RESTRICT,
    chapter_number INTEGER NOT NULL CHECK(chapter_number > 0),
    verse_count INTEGER NOT NULL CHECK(verse_count > 0),
    UNIQUE(book_id, chapter_number)
);

CREATE TABLE verses (
    id INTEGER PRIMARY KEY,
    version_id INTEGER NOT NULL REFERENCES bible_versions(id) ON DELETE RESTRICT,
    book_id INTEGER NOT NULL REFERENCES books(id) ON DELETE RESTRICT,
    chapter_id INTEGER NOT NULL REFERENCES chapters(id) ON DELETE RESTRICT,
    chapter_number INTEGER NOT NULL CHECK(chapter_number > 0),
    verse_number INTEGER NOT NULL CHECK(verse_number > 0),
    text TEXT NOT NULL CHECK(length(trim(text)) > 0),
    UNIQUE(version_id, book_id, chapter_number, verse_number)
);

CREATE INDEX idx_chapters_book ON chapters(book_id, chapter_number);
CREATE INDEX idx_verses_reference ON verses(book_id, chapter_number, verse_number);
CREATE INDEX idx_verses_version_reference ON verses(version_id, book_id, chapter_number, verse_number);

CREATE VIRTUAL TABLE verses_fts USING fts5(
    version_id UNINDEXED,
    book_id UNINDEXED,
    chapter_number UNINDEXED,
    verse_number UNINDEXED,
    text,
    tokenize = 'unicode61 remove_diacritics 2'
);

CREATE TABLE database_meta (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);
