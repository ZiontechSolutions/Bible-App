from __future__ import annotations
from pathlib import Path
import argparse, json, sys, subprocess

ROOT=Path(__file__).resolve().parents[1]
PROJECT=ROOT.parent
sys.path.insert(0,str(ROOT/"parser"))
sys.path.insert(0,str(ROOT/"validators"))
sys.path.insert(0,str(ROOT/"database_builder"))

from prepare_sources import safe_extract
from validate_bible import validate
from build_database import build

def main():
    p=argparse.ArgumentParser(description="Build the production Bible SQLite database from the original source archives.")
    p.add_argument("--english-zip",type=Path,default=ROOT/"source_archives"/"English Bible.zip")
    p.add_argument("--swahili-zip",type=Path,default=ROOT/"source_archives"/"swahili.zip")
    p.add_argument("--skip-extract",action="store_true",help="Use already-extracted source directories.")
    a=p.parse_args()
    enzip=a.english_zip.resolve(); swzip=a.swahili_zip.resolve()
    if not enzip.exists() or not swzip.exists():
        raise SystemExit("Source ZIP missing. Put the original archives in bible_data/source_archives/.")
    ensrc=ROOT/"source"/"english"; swsrc=ROOT/"source"/"swahili"
    if not a.skip_extract:
        safe_extract(enzip,ensrc)
        safe_extract(swzip,swsrc)
    report_path=ROOT/"reports"/"validation_report.json"
    report=validate(enzip,swzip)
    report_path.parent.mkdir(parents=True,exist_ok=True)
    report_path.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf-8")
    if not report["pass"]:
        print("VALIDATION FAILED. Database was not built.")
        print(json.dumps(report,ensure_ascii=False,indent=2))
        raise SystemExit(1)
    result=build(enzip,swzip,ROOT/"output"/"bible.db")
    (ROOT/"reports"/"build_report.json").write_text(json.dumps(result,indent=2),encoding="utf-8")
    print("\n=== BIBLE DATABASE BUILD SUCCESS ===")
    print(f"Books: {result['books']}")
    print(f"Chapters: {result['chapters']}")
    print(f"Verses per translation: {result['verses_per_translation']:,}")
    print(f"Total verses: {result['verses_total']:,}")
    print(f"SQLite integrity: {result['integrity']}")
    print(f"Database: {result['database']}")
    print(f"Validation report: {report_path}")
if __name__=="__main__": main()
