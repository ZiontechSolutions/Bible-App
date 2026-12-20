from __future__ import annotations
from pathlib import Path
import json, hashlib, sys
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "parser"))
from bible_parser import BOOKS, parse_english_zip, parse_swahili_zip

KNOWN_SOURCE_WARNINGS = {
    # These are known defects in the supplied English archive. The parser intentionally
    # ignores the appended material and imports only lines matching the file's book/chapter.
    "Bible/Job/Job_42.txt",
    "Bible/Lamentations/Lamentations_05.txt",
}

def sha256(path: Path) -> str:
    h=hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda:f.read(1024*1024), b""): h.update(chunk)
    return h.hexdigest()

def validate(english_zip: Path, swahili_zip: Path) -> dict:
    en, en_issues = parse_english_zip(english_zip)
    sw, sw_issues = parse_swahili_zip(swahili_zip)

    en_refs={(r.book_id,r.chapter,r.verse) for r in en}
    sw_refs={(r.book_id,r.chapter,r.verse) for r in sw}
    duplicates_en = len(en) - len(en_refs)
    duplicates_sw = len(sw) - len(sw_refs)

    en_counts={(r.book_id,r.chapter):0 for r in en}
    sw_counts={(r.book_id,r.chapter):0 for r in sw}
    for r in en: en_counts[(r.book_id,r.chapter)] += 1
    for r in sw: sw_counts[(r.book_id,r.chapter)] += 1

    expected_chapters = {}
    for b in BOOKS:
        # Chapter count is derived from the actual source files, not hard-coded here.
        expected_chapters[b.id] = set()

    for r in en: expected_chapters[r.book_id].add(r.chapter)
    for r in sw:
        expected_chapters[r.book_id].add(r.chapter)

    missing_book_ids=[b.id for b in BOOKS if not expected_chapters[b.id]]
    mismatched_chapters=[]
    for b in BOOKS:
        ec=sorted(c for (bid,c) in en_counts if bid==b.id)
        sc=sorted(c for (bid,c) in sw_counts if bid==b.id)
        if ec != sc:
            mismatched_chapters.append({"book":b.english_name,"english":ec,"swahili":sc})

    count_mismatches=[]
    for ref in sorted(en_refs | sw_refs):
        if en_counts.get(ref,0) != sw_counts.get(ref,0):
            count_mismatches.append(ref)

    unknown_warnings=[]
    for issue in en_issues:
        if issue.severity=="warning" and issue.source_file not in KNOWN_SOURCE_WARNINGS:
            unknown_warnings.append(issue.__dict__)
    for issue in sw_issues:
        if issue.severity=="warning":
            unknown_warnings.append(issue.__dict__)

    errors=[i.__dict__ for i in en_issues+sw_issues if i.severity=="error"]

    report={
        "english_zip":{"path":str(english_zip),"sha256":sha256(english_zip)},
        "swahili_zip":{"path":str(swahili_zip),"sha256":sha256(swahili_zip)},
        "books":len(BOOKS),
        "english_verses":len(en),
        "swahili_verses":len(sw),
        "english_unique_references":len(en_refs),
        "swahili_unique_references":len(sw_refs),
        "reference_gaps":{"english_only":sorted(list(en_refs-sw_refs)),"swahili_only":sorted(list(sw_refs-en_refs))},
        "duplicate_english":duplicates_en,
        "duplicate_swahili":duplicates_sw,
        "chapter_mismatches":mismatched_chapters,
        "verse_count_mismatches":count_mismatches[:100],
        "errors":errors,
        "unknown_warnings":unknown_warnings,
        "known_source_warnings":[i.__dict__ for i in en_issues if i.severity=="warning"],
        "pass": (
            len(BOOKS)==66 and len(missing_book_ids)==0 and
            len(en)==len(sw)==31102 and len(en_refs)==31102 and len(sw_refs)==31102 and
            not duplicates_en and not duplicates_sw and not mismatched_chapters and
            not count_mismatches and not errors and not unknown_warnings
        )
    }
    return report

if __name__=="__main__":
    import argparse
    p=argparse.ArgumentParser()
    p.add_argument("--english",type=Path,required=True)
    p.add_argument("--swahili",type=Path,required=True)
    p.add_argument("--json",type=Path)
    a=p.parse_args()
    report=validate(a.english,a.swahili)
    if a.json:
        a.json.parent.mkdir(parents=True,exist_ok=True)
        a.json.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf-8")
    print(json.dumps(report,ensure_ascii=False,indent=2))
    raise SystemExit(0 if report["pass"] else 1)
