"""Conservative early-stage source count, not an official contest LOC verdict.

Excludes tests, examples, generated files, blank/comment-only lines and lines
containing only structural punctuation. Current production syntax uses line
comments; fail rather than miscount future block-comment or multiline strings.
"""
from pathlib import Path
import json
import sys

root = Path(__file__).resolve().parents[1]
totals = {"production": 0, "tests": 0, "examples": 0, "host_binding": 0}
files = []
for path in sorted(root.rglob("*.mbt")):
    relative = path.relative_to(root)
    if any(part in {"_build", "target", ".git", ".private", ".mooncakes"}
           for part in relative.parts):
        continue
    if path.name.endswith(("_test.mbt", "_wbtest.mbt")):
        category = "tests"
    elif relative.parts[0] == "examples":
        category = "examples"
    else:
        category = "production"
    count = 0
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        text = line.strip()
        if text.startswith("//") or not text:
            continue
        if text.startswith(("#|", "$|")):
            totals["host_binding"] += 1
            continue
        if "/*" in text or "*/" in text:
            raise SystemExit(f"Manual lexical review required: {relative}")
        if text.strip("{}[](),;"):
            count += 1
    totals[category] += count
    files.append({"path": relative.as_posix(), "category": category, "lines": count})
print(json.dumps({"counts": totals, "files": files}, indent=2))
if len(sys.argv) == 2 and totals["production"] < int(sys.argv[1]):
    raise SystemExit("Production source target has not been reached")
