import sqlite3

db = r"assets/database/bible.db"
conn = sqlite3.connect(db)

print("=== DATABASE TABLES AND COLUMNS ===")

tables = conn.execute("""
    SELECT name
    FROM sqlite_master
    WHERE type = 'table'
      AND name NOT LIKE 'sqlite_%'
    ORDER BY name
""").fetchall()

for (table,) in tables:
    print(f"\nTABLE: {table}")
    for column in conn.execute(f'PRAGMA table_info("{table}")'):
        print(f"  {column[1]} ({column[2]})")

conn.close()
