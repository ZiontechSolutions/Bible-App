from __future__ import annotations
from pathlib import Path
import argparse, zipfile, shutil

def safe_extract(zip_path:Path, target:Path):
    target=target.resolve()
    with zipfile.ZipFile(zip_path) as z:
        for info in z.infolist():
            dest=(target/info.filename).resolve()
            if dest != target and target not in dest.parents:
                raise RuntimeError(f"Unsafe ZIP path: {info.filename}")
        target.mkdir(parents=True,exist_ok=True)
        z.extractall(target)

def main():
    p=argparse.ArgumentParser(description="Safely extract the two Bible source archives.")
    p.add_argument("--english",type=Path,required=True)
    p.add_argument("--swahili",type=Path,required=True)
    p.add_argument("--english-target",type=Path,required=True)
    p.add_argument("--swahili-target",type=Path,required=True)
    a=p.parse_args()
    for t in (a.english_target,a.swahili_target):
        if t.exists(): shutil.rmtree(t)
        t.mkdir(parents=True,exist_ok=True)
    safe_extract(a.english,a.english_target)
    safe_extract(a.swahili,a.swahili_target)
    print("Source extraction complete.")
if __name__=="__main__": main()
