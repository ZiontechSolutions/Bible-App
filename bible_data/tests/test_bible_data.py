import json, sqlite3, sys, unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"parser"))
sys.path.insert(0,str(ROOT/"validators"))
from bible_parser import BOOKS, parse_english_zip, parse_swahili_zip
from validate_bible import validate

EN=ROOT/"source_archives"/"English Bible.zip"
SW=ROOT/"source_archives"/"swahili.zip"
DB=ROOT/"output"/"bible.db"

class BibleDataTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not DB.exists():
            raise unittest.SkipTest("Run build_bible.bat before database tests.")

    def test_66_books(self):
        self.assertEqual(len(BOOKS),66)

    def test_source_validation(self):
        report=validate(EN,SW)
        self.assertTrue(report["pass"], report)

    def test_database_integrity(self):
        con=sqlite3.connect(DB)
        self.assertEqual(con.execute("PRAGMA integrity_check").fetchone()[0],"ok")
        self.assertEqual(con.execute("SELECT COUNT(*) FROM books").fetchone()[0],66)
        self.assertEqual(con.execute("SELECT COUNT(*) FROM chapters").fetchone()[0],1189)
        self.assertEqual(con.execute("SELECT COUNT(*) FROM verses").fetchone()[0],62204)
        self.assertEqual(con.execute("SELECT COUNT(*) FROM verses_fts").fetchone()[0],62204)
        con.close()

    def test_parallel_reference_counts(self):
        con=sqlite3.connect(DB)
        rows=con.execute("""SELECT book_id,chapter_number,verse_number,COUNT(*)
                            FROM verses GROUP BY book_id,chapter_number,verse_number
                            HAVING COUNT(*) != 2""").fetchall()
        self.assertEqual(rows,[])
        con.close()

    def test_fts_search(self):
        con=sqlite3.connect(DB)
        rows=con.execute("SELECT rowid FROM verses_fts WHERE verses_fts MATCH ? LIMIT 5",("love",)).fetchall()
        # The exact English hit count is not fixed here; only prove the FTS index answers.
        self.assertGreater(len(rows),0)
        con.close()

if __name__=="__main__":
    unittest.main(verbosity=2)
