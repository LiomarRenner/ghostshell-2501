#!/usr/bin/env python3
"""Check relative Markdown links and #anchors (GitHub-style slugs) under a directory.

Usage: python3 -I tests/check-links.py [root]   (default: the current directory)
Exit status 1 when a linked file or section does not exist.
"""
import pathlib
import re
import sys

HEADING = re.compile(r"^#{1,6} (.+)$", re.M)
LINK = re.compile(r"\]\(([^)\s]+)\)")
FENCE = re.compile(r"^```.*?^```", re.M | re.S)


def slug(heading: str) -> str:
    heading = re.sub(r"[^\w\- ]", "", heading.strip().lower())
    return heading.replace(" ", "-")


def main() -> int:
    root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()
    files = [f for f in root.rglob("*.md") if ".git" not in f.parts]
    anchors = {f: {slug(h) for h in HEADING.findall(FENCE.sub("", f.read_text()))} for f in files}
    problems = 0
    for f in files:
        for target in LINK.findall(FENCE.sub("", f.read_text())):
            if re.match(r"^[a-z]+:", target):
                continue
            path, _, anchor = target.partition("#")
            dest = (f.parent / path).resolve() if path else f
            if dest.is_dir():
                continue
            if not dest.exists():
                print(f"missing file: {f.relative_to(root)} -> {target}")
                problems += 1
            elif anchor and dest.suffix == ".md" and anchor not in anchors.get(dest, set()):
                print(f"missing section: {f.relative_to(root)} -> {target}")
                problems += 1
    print(f"links: {problems} problem(s) in {len(files)} file(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
