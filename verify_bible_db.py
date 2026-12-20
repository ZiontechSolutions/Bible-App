import sqlite3

db = r"assets\database\bible.db"
phrase = "For other languages please go to www.wordproject.org"

conn = sqlite3.connect(db)

print("=== BIBLE DATABASE VERIFICATION ===")
print("SQLite integrity:", conn.execute("PRAGMA integrity_check").fetchone()[0])

for code, name in conn.execute(
    "SELECT code, name FROM bible_versions ORDER BY id"
).fetchall():
    count = conn.execute(
        """
        SELECT COUNT(*)
        FROM verses v
        JOIN bible_versions bv ON bv.id = v.version_id
        WHERE bv.code = ?
          AND instr(lower(v.text), lower(?)) > 0
        """,
        (code, phrase)
    ).fetchone()[0]

    print(f"{name} ({code}) — footer matches: {count}")

    if count:
        rows = conn.execute(
            """
            SELECT b.english_name, v.chapter_number, v.verse_number, v.text
            FROM verses v
            JOIN books b ON b.id = v.book_id
            JOIN bible_versions bv ON bv.id = v.version_id
            WHERE bv.code = ?
              AND instr(lower(v.text), lower(?)) > 0
            LIMIT 10
            """,
            (code, phrase)
        ).fetchall()

        for row in rows:
            print(" ", row)

print("\n=== VERSE TOTALS ===")
for row in conn.execute(
    """
    SELECT bv.code, COUNT(*)
    FROM verses v
    JOIN bible_versions bv ON bv.id = v.version_id
    GROUP BY bv.code
    ORDER BY bv.id
    """
):
    print(f"{row[0]}: {row[1]}")

conn.close()
