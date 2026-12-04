#!/usr/bin/env python3
"""Append one survey result. Rejects a third sentence and a repeated package."""

import argparse
import json
import re
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESULTS = ROOT / "results.json"
APPS = ROOT / "apps.json"
SENTENCE = re.compile(r"(?<=[.!?])\s+")


def sentences(text):
    parts = [part.strip() for part in SENTENCE.split(text.strip()) if part.strip()]
    return parts


def port80_value(text):
    value = text.strip().lower()
    if value in ("true", "yes", "1"):
        return True
    if value in ("false", "no", "0"):
        return False
    raise SystemExit("port80 must be true or false")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--package", required=True)
    parser.add_argument("--name", required=True)
    parser.add_argument("--duration", required=True, type=int)
    parser.add_argument("--port80", required=True)
    parser.add_argument("--notes", required=True)
    parser.add_argument("--tested-at", default="")
    args = parser.parse_args()

    if args.duration < 0:
        raise SystemExit("duration must be zero or more")
    notes = sentences(args.notes)
    if len(notes) < 1 or len(notes) > 2:
        raise SystemExit("notes must be one or two sentences")

    known = {row["package"] for row in json.loads(APPS.read_text(encoding="utf-8"))["apps"]}
    if args.package not in known:
        raise SystemExit("package is not in apps.json")

    results = json.loads(RESULTS.read_text(encoding="utf-8"))
    if any(row.get("package") == args.package for row in results):
        raise SystemExit("package already has a result")

    tested_at = args.tested_at.strip() or datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    results.append({
        "package": args.package,
        "name": args.name,
        "tested_at": tested_at,
        "duration_sec": args.duration,
        "port80": port80_value(args.port80),
        "notes": " ".join(notes),
    })
    RESULTS.write_text(json.dumps(results, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
