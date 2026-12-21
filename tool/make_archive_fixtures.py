#!/usr/bin/env python3
"""Make the small comic archives used by the archive tests.

Every format gets the same awkward set of names (case, numbering without
zero padding, nested folders, dot-files, __MACOSX, non-image files,
non-ASCII), so page order and filtering can be checked against comicbox
(see comiccatcher tests/golden/dump_golden.py --archives).

Needs: python3, rar (RARLab CLI), 7z. RAR 7 can no longer create RAR4
archives, so RAR4 is covered by the opt-in local corpus test instead
(test/data/archive_corpus_test.dart, CC_ARCHIVE_CORPUS=<dir>). Writes test/fixtures/archives/.
Usage:  python3 tool/make_archive_fixtures.py
"""
import hashlib
import io
import os
import shutil
import subprocess
import tarfile
import tempfile
import zipfile
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "test" / "fixtures" / "archives"

NAMES = [
    "Page10.jpg", "page2.jpg", "page1.JPG", "cover.png", "sub/inner.webp",
    "notes.txt", "ComicInfo.xml", ".hidden.jpg", "__MACOSX/._page1.jpg",
    "Zed.gif", "émile.jpg", "a.jxl", "b.bmp", "sub/.DS_Store",
]

COMIC_INFO = b"<?xml version='1.0'?><ComicInfo><Title>Fixture</Title><PageCount>9</PageCount></ComicInfo>"


def content(name: str) -> bytes:
    """Deterministic bytes, compressible enough to exercise the codecs."""
    if name == "ComicInfo.xml":
        return COMIC_INFO
    seed = hashlib.sha256(name.encode()).digest()
    body = (seed * 125)[:4000]
    noise = hashlib.sha256(seed).digest() * 8
    return name.encode() + b"\n" + body + noise


def populate(root: Path) -> None:
    for n in NAMES:
        p = root / n
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(content(n))


def main() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "src"
        populate(src)
        rel = [n for n in NAMES]

        with zipfile.ZipFile(OUT / "deflate.cbz", "w", zipfile.ZIP_DEFLATED) as z:
            for n in rel:
                z.write(src / n, n)
        with zipfile.ZipFile(OUT / "stored.cbz", "w", zipfile.ZIP_STORED) as z:
            for n in rel:
                z.write(src / n, n)
        with tarfile.open(OUT / "plain.cbt", "w") as t:
            for n in rel:
                t.add(src / n, n)

        def run(*cmd: str) -> None:
            subprocess.run(cmd, cwd=src, check=True, stdout=subprocess.DEVNULL)

        run("rar", "a", "-idq", "-ma5", "-m3", str(OUT / "rar5.cbr"), *rel)
        run("rar", "a", "-idq", "-ma5", "-m0", str(OUT / "rar5_stored.cbr"), *rel)
        run("rar", "a", "-idq", "-ma5", "-m5", "-s", str(OUT / "rar5_solid.cbr"), *rel)
        run("7z", "a", "-bd", "-t7z", "-ms=on", "-mx=5", str(OUT / "solid.cb7"), *rel)
        run("7z", "a", "-bd", "-t7z", "-ms=off", "-mx=5", str(OUT / "nonsolid.cb7"), *rel)

    for f in sorted(OUT.iterdir()):
        print(f"{f.name:20} {f.stat().st_size:7} bytes")


if __name__ == "__main__":
    main()
