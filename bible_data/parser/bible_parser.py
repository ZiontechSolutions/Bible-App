from __future__ import annotations
from dataclasses import dataclass, asdict
from pathlib import Path
import json, re, zipfile
from typing import Iterable

ROOT = Path(__file__).resolve().parents[1]
BOOK_MAP = json.loads((ROOT / "book_map.json").read_text(encoding="utf-8"))

@dataclass(frozen=True)
class BookSpec:
    id: int
    number: int
    testament: str
    english_name: str
    english_folder: str
    english_aliases: tuple[str, ...]
    swahili_name: str
    swahili_folder: str
    swahili_aliases: tuple[str, ...]

BOOKS = tuple(BookSpec(
    id=x["id"], number=x["number"], testament=x["testament"],
    english_name=x["english_name"], english_folder=x["english_folder"],
    english_aliases=tuple(x["english_aliases"]),
    swahili_name=x["swahili_name"], swahili_folder=x["swahili_folder"],
    swahili_aliases=tuple(x["swahili_aliases"])
) for x in BOOK_MAP)

EN_BY_FOLDER = {b.english_folder: b for b in BOOKS}
EN_BY_ALIAS = {alias: b for b in BOOKS for alias in b.english_aliases}
SW_BY_FOLDER = {b.swahili_folder: b for b in BOOKS}

@dataclass
class VerseRecord:
    book_id: int
    chapter: int
    verse: int
    text: str
    source_file: str
    source_line: int
    version: str

@dataclass
class SourceIssue:
    severity: str
    kind: str
    source_file: str
    source_line: int | None
    message: str

def chapter_from_filename(filename: str) -> int | None:
    # Handles both Book_01.txt and Psalm 1.txt.
    m = re.search(r"(?:_| )(\d+)\.txt$", filename, re.IGNORECASE)
    return int(m.group(1)) if m else None

def parse_english_zip(zip_path: Path) -> tuple[list[VerseRecord], list[SourceIssue]]:
    records: list[VerseRecord] = []
    issues: list[SourceIssue] = []
    with zipfile.ZipFile(zip_path) as z:
        for name in z.namelist():
            if not name.lower().endswith(".txt"):
                continue
            parts = Path(name).parts
            if len(parts) < 3:
                issues.append(SourceIssue("error","invalid_path",name,None,"Expected translation/book/chapter.txt path."))
                continue
            folder, filename = parts[-2], parts[-1]
            book = EN_BY_FOLDER.get(folder)
            chapter = chapter_from_filename(filename)
            if book is None:
                issues.append(SourceIssue("error","unknown_book_folder",name,None,f"Unknown English book folder: {folder}"))
                continue
            if chapter is None:
                issues.append(SourceIssue("error","invalid_chapter_filename",name,None,"Could not determine chapter number from filename."))
                continue

            extra = 0
            for line_no, raw in enumerate(z.read(name).decode("utf-8-sig").splitlines(), 1):
                line = raw.strip()
                if not line:
                    continue
                m = re.match(r"^(.+?)\s+(\d+):(\d+)\s+(.*)$", line)
                if not m:
                    issues.append(SourceIssue("error","malformed_line",name,line_no,"Line does not contain an English Scripture reference."))
                    continue
                raw_book, ref_chapter, ref_verse, text = m.group(1).strip(), int(m.group(2)), int(m.group(3)), m.group(4).strip()
                content_book = EN_BY_ALIAS.get(raw_book)
                if content_book is book and ref_chapter == chapter:
                    if not text:
                        issues.append(SourceIssue("error","empty_verse",name,line_no,f"Empty text for {book.english_name} {chapter}:{ref_verse}."))
                    records.append(VerseRecord(book.id,chapter,ref_verse,text,name,line_no,"KJV"))
                else:
                    # Some supplied files contain appended chapters/books. We do not import them.
                    extra += 1
            if extra:
                issues.append(SourceIssue("warning","embedded_extra_content",name,None,
                    f"Ignored {extra} lines whose reference did not match the expected book/chapter."))
    return records, issues

def parse_swahili_zip(zip_path: Path) -> tuple[list[VerseRecord], list[SourceIssue]]:
    records: list[VerseRecord] = []
    issues: list[SourceIssue] = []
    with zipfile.ZipFile(zip_path) as z:
        for name in z.namelist():
            if not name.lower().endswith(".txt"):
                continue
            parts = Path(name).parts
            if len(parts) < 2:
                issues.append(SourceIssue("error","invalid_path",name,None,"Expected book/chapter.txt path."))
                continue
            folder, filename = parts[-2], parts[-1]
            book = SW_BY_FOLDER.get(folder)
            chapter = chapter_from_filename(filename)
            if book is None:
                issues.append(SourceIssue("error","unknown_book_folder",name,None,f"Unknown Swahili book folder: {folder}"))
                continue
            if chapter is None:
                issues.append(SourceIssue("error","invalid_chapter_filename",name,None,"Could not determine chapter number from filename."))
                continue

            current_index: int | None = None
            for line_no, raw in enumerate(z.read(name).decode("utf-8-sig").splitlines(), 1):
                line = raw.strip()
                if not line:
                    continue
                if re.match(r"^(MLANGO|SURA)\s+\d+\b", line, re.IGNORECASE):
                    continue
                m = re.match(r"^(\d+)\s+(.*)$", line)
                if m:
                    verse = int(m.group(1))
                    text = m.group(2).strip()
                    if current_index is not None and verse <= records[current_index].verse:
                        issues.append(SourceIssue("error","verse_order",name,line_no,
                            f"Verse {verse} is not after verse {records[current_index].verse}."))
                    records.append(VerseRecord(book.id,chapter,verse,text,name,line_no,"SWA"))
                    current_index = len(records) - 1
                elif current_index is None:
                    # In the supplied files, verse 1 is unnumbered immediately after the chapter heading.
                    records.append(VerseRecord(book.id,chapter,1,line,name,line_no,"SWA"))
                    current_index = len(records) - 1
                else:
                    prior = records[current_index]
                    records[current_index] = VerseRecord(
                        prior.book_id, prior.chapter, prior.verse,
                        f"{prior.text} {line}".strip(),
                        prior.source_file, prior.source_line, prior.version
                    )
    return records, issues

def expected_book_chapter_counts(records: Iterable[VerseRecord]) -> dict[int, dict[int, int]]:
    result: dict[int, dict[int, int]] = {}
    for r in records:
        result.setdefault(r.book_id, {})
        result[r.book_id][r.chapter] = result[r.book_id].get(r.chapter, 0) + 1
    return result
