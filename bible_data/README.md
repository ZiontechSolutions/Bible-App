# Bible (KJV & Swahili) — Bible Data Build System

This directory is the **build-time source/data pipeline** for the Bible application.

## Critical deployment rule

The end user **does not import Bible files**.

The `.txt` files and ZIP archives are development/build-time sources only.

The production flow is:

```text
English Bible ZIP + Swahili ZIP
             |
             v
        source parser
             |
             v
         validation
             |
             v
      SQLite + FTS5
             |
             v
        bible.db
             |
             v
 Flutter application asset
             |
             v
 Android / iOS / Windows / Web
```

The final application will ship with the Bible database bundled as an application asset. On first launch the Flutter application will install/copy that database into its local application storage. The user is never asked to import a book or chapter.

## Source layout

Keep the original book-folder structure. Do **not** flatten chapter files.

```text
source/
  english/
    Bible/
      Genesis/
      Exodus/
      ...
  swahili/
    Mwanzo/
    Kutoka/
    ...
```

The original ZIP files are stored in:

```text
source_archives/
  English Bible.zip
  swahili.zip
```

The build script extracts them safely before a local build.

## Build on Windows

Requirements:

- Python 3.11+ recommended
- No third-party Python packages are required

Double-click:

```text
build_bible.bat
```

or run:

```powershell
.\build_bible.ps1
```

The builder will:

1. Extract the two source archives.
2. Parse all 66 books.
3. Parse all 1,189 chapters.
4. Parse all 31,102 KJV verses.
5. Parse all 31,102 Swahili verses.
6. Validate the canonical references.
7. Validate English/Swahili reference alignment.
8. Build SQLite.
9. Build the FTS5 search index.
10. Run SQLite integrity checking.
11. Write validation/build reports.

Output:

```text
output/bible.db
reports/validation_report.json
reports/build_report.json
```

## Expected database totals

- Books: 66
- Chapters: 1,189
- KJV verses: 31,102
- Swahili verses: 31,102
- Total stored verses: 62,204
- FTS5 rows: 62,204

## Source anomalies handled explicitly

The supplied English archive contains two known chapter-file contamination issues:

```text
Bible/Job/Job_42.txt
Bible/Lamentations/Lamentations_05.txt
```

Those files contain the correct chapter followed by appended material from later Scripture. The parser **does not import the appended material**. It imports only lines whose Scripture reference matches the book/chapter represented by the file.

These anomalies are recorded as warnings. Any new unexpected source anomaly causes validation to fail instead of silently entering the database.

The source ZIP files themselves are never modified.

## Tests

After a successful build:

```powershell
cd tests
.\run_tests.bat
```

or:

```powershell
python -m unittest discover -s tests -p "test_*.py" -v
```

Current test suite covers:

- 66-book map
- Source validation
- SQLite integrity
- 1,189 chapters
- 62,204 verse records
- KJV/Swahili parallel reference integrity
- FTS5 search

## Database model

Core tables:

```text
bible_versions
books
chapters
verses
verses_fts
database_meta
```

The `books` table uses a canonical numeric ID so English and Swahili never depend on matching display names.

Example:

```text
book_id = 43
English = John
Swahili = Yohana
```

Both translations then reference the same canonical book.

## Why this is designed this way

The database is the application's Scripture source of truth.

The Flutter UI should never:

- read `.txt` files
- parse Bible chapters
- depend on book-folder names
- hard-code chapter counts
- hard-code verse counts
- require a Bible import

Instead:

```text
Flutter Reader
     |
     v
Bible Repository
     |
     v
SQLite
```

This also prepares the same core Bible database for later Android, iOS, Windows and Web targets.

## Next application integration

The next project will create the Flutter application and place:

```text
bible_data/output/bible.db
```

under the Flutter project's bundled assets, for example:

```text
bible_app/
  assets/
    database/
      bible.db
```

The application will then install that bundled database automatically on first launch.

The user experience will therefore be:

```text
Install Bible (KJV & Swahili)
             |
             v
       Open application
             |
             v
      Bible is already there
             |
             v
      Read / Search / Study
             |
             v
           Offline
```

No Bible-file import screen will exist.
