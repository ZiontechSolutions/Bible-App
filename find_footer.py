import sqlite3

db = r"assets/database/bible.db"
phrase = "For other languages please go to www.wordproject.org"

conn = sqlite3.connect(db)

print("=== SEARCH RESULTS ===")

tables = conn.execute("""
    SELECT name
    FROM sqlite_master
    WHERE type = 'table'
      AND name NOT LIKE 'sqlite_%'
""").fetchall()

for (table,) in tables:
    columns = conn.execute(f'PRAGMA table_info("{table}")').fetchall()

    for column in columns:
        name = column[1]

        try:
            query = f'SELECT * FROM "{table}" WHERE CAST("{name}" AS TEXT) LIKE ?'
            rows = conn.execute(query, (f"%{phrase}%",)).fetchall()

            if rows:
                print(f"\nTable: {table}")
                print(f"Column: {name}")
                print(f"Matching records: {len(rows)}")

                for row in rows[:3]:
                    print(" ", row)

        except sqlite3.Error:
            continue

conn.close()
