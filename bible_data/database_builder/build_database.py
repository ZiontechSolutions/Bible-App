from __future__ import annotations
from pathlib import Path
import sqlite3, sys, json, time
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"parser"))
from bible_parser import BOOKS, parse_english_zip, parse_swahili_zip
SCHEMA=ROOT/"database_builder"/"schema.sql"

def build(english_zip:Path, swahili_zip:Path, output:Path):
    en,en_issues=parse_english_zip(english_zip)
    sw,sw_issues=parse_swahili_zip(swahili_zip)
    enrefs={(r.book_id,r.chapter,r.verse) for r in en}
    swrefs={(r.book_id,r.chapter,r.verse) for r in sw}
    if len(BOOKS)!=66 or len(en)!=31102 or len(sw)!=31102 or enrefs!=swrefs:
        raise RuntimeError("Validation failed: expected 66 books, 31,102 verses per translation, and identical references.")
    output.parent.mkdir(parents=True,exist_ok=True)
    if output.exists(): output.unlink()
    conn=sqlite3.connect(output)
    conn.execute("PRAGMA foreign_keys=ON")
    conn.execute("PRAGMA journal_mode=DELETE")
    conn.execute("PRAGMA synchronous=NORMAL")
    conn.executescript(SCHEMA.read_text(encoding="utf-8"))

    conn.executemany("INSERT INTO bible_versions(id,code,name,language,is_default) VALUES(?,?,?,?,?)",
        [(1,"KJV","King James Version","en",1),(2,"SWA","Swahili Bible","sw",0)])
    conn.executemany("""INSERT INTO books(id,canonical_number,english_name,swahili_name,testament)
                       VALUES(?,?,?,?,?)""",
        [(b.id,b.number,b.english_name,b.swahili_name.replace("_"," "),b.testament) for b in BOOKS])

    chapter_keys=sorted({(r.book_id,r.chapter) for r in en})
    chapter_id={}
    for i,(book_id,ch) in enumerate(chapter_keys,1):
        chapter_id[(book_id,ch)]=i
    counts={}
    for r in en: counts[(r.book_id,r.chapter)]=counts.get((r.book_id,r.chapter),0)+1
    conn.executemany("INSERT INTO chapters(id,book_id,chapter_number,verse_count) VALUES(?,?,?,?)",
        [(chapter_id[k],k[0],k[1],counts[k]) for k in chapter_keys])

    rows=[]
    vid=1
    for version_id, records in ((1,en),(2,sw)):
        for r in sorted(records,key=lambda x:(x.book_id,x.chapter,x.verse)):
            rows.append((vid,version_id,r.book_id,chapter_id[(r.book_id,r.chapter)],r.chapter,r.verse,r.text))
            vid+=1
    conn.executemany("""INSERT INTO verses(id,version_id,book_id,chapter_id,chapter_number,verse_number,text)
                        VALUES(?,?,?,?,?,?,?)""",rows)

    # Standalone FTS5 table: it is deliberately populated from the validated verses.
    conn.execute("INSERT INTO verses_fts(rowid,version_id,book_id,chapter_number,verse_number,text) "
                 "SELECT id,version_id,book_id,chapter_number,verse_number,text FROM verses")
    conn.execute("INSERT INTO database_meta(key,value) VALUES(?,?)",("schema_version","1"))
    conn.execute("INSERT INTO database_meta(key,value) VALUES(?,?)",("build_timestamp_utc",time.strftime("%Y-%m-%dT%H:%M:%SZ",time.gmtime())))
    conn.execute("INSERT INTO database_meta(key,value) VALUES(?,?)",("kjv_verse_count",str(len(en))))
    conn.execute("INSERT INTO database_meta(key,value) VALUES(?,?)",("swahili_verse_count",str(len(sw))))
    conn.execute("INSERT INTO database_meta(key,value) VALUES(?,?)",("source_english",str(english_zip.name)))
    conn.execute("INSERT INTO database_meta(key,value) VALUES(?,?)",("source_swahili",str(swahili_zip.name)))
    conn.commit()
    integrity=conn.execute("PRAGMA integrity_check").fetchone()[0]
    if integrity!="ok": raise RuntimeError(f"SQLite integrity_check failed: {integrity}")
    conn.close()
    return {"database":str(output),"books":66,"chapters":len(chapter_keys),"verses_per_translation":31102,"verses_total":62204,"integrity":integrity}

if __name__=="__main__":
    import argparse
    p=argparse.ArgumentParser()
    p.add_argument("--english",type=Path,required=True); p.add_argument("--swahili",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    a=p.parse_args()
    print(json.dumps(build(a.english,a.swahili,a.output),indent=2))
