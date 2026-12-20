import sqlite3

databases = {
    "Rebuilt database": r"C:\Dev\Projects\BibleApp\bible_data\output\bible.db",
    "Flutter asset database": r"C:\Dev\Projects\BibleApp\bible_app\assets\database\bible.db",
}

for label, path in databases.items():
    print(f"\n=== {label} ===")
    conn = sqlite3.connect(path)

    row = conn.execute(
        """
        SELECT v.text
        FROM verses v
        JOIN books b ON b.id = v.book_id
        JOIN bible_versions bv ON bv.id = v.version_id
        WHERE b.english_name = ?
          AND v.chapter_number = ?
          AND v.verse_number = ?
          AND bv.code = ?
        """,
        ("Exodus", 40, 38, "SWA"),
    ).fetchone()

    if row:
        print("Swahili Exodus 40:38:")
        print(row[0])
        print(
            "Contains footer:",
            "wordproject.org" in row[0].lower(),
        )
    else:
        print("Verse not found. Check the database schema and version code.")

    conn.close()
