#!/usr/bin/env python3
"""
Parse an Excel (.xlsx) or CSV file into a JSON list of feature dicts.

Expected columns (case-insensitive, whitespace-stripped):
  - Feature Name   (also: Feature, Title, Name)
  - Desired Outcome (also: Outcome, Goal, Expected Result)
  - Acceptance Criteria (also: AC, Criteria, Done When)

Outputs JSON to stdout. Each entry:
  {
    "feature_name": "...",
    "desired_outcome": "...",
    "acceptance_criteria": ["item 1", "item 2", ...]
  }
"""

import sys
import json
import re

def normalize_col(name: str) -> str:
    return re.sub(r"[\s_-]+", " ", name.strip().lower())

FEATURE_ALIASES = {"feature name", "feature", "title", "name"}
OUTCOME_ALIASES = {"desired outcome", "outcome", "goal", "expected result", "expected outcome"}
CRITERIA_ALIASES = {"acceptance criteria", "ac", "criteria", "done when", "acceptance criterion"}

def find_col(headers: list, aliases: set) -> int | None:
    for i, h in enumerate(headers):
        if normalize_col(h) in aliases:
            return i
    return None

def split_criteria(raw: str) -> list[str]:
    if not raw or str(raw).strip() in ("", "nan"):
        return []
    raw = str(raw).strip()
    # Split on newlines or numbered/bulleted list markers
    items = re.split(r"\n|;\s*|(?<=\w)\.\s+(?=[A-Z])", raw)
    items = [re.sub(r"^[\s\-\*\d\.]+", "", item).strip() for item in items]
    return [item for item in items if item]

def parse(filepath: str) -> list[dict]:
    if filepath.endswith(".csv"):
        import csv
        with open(filepath, newline="", encoding="utf-8-sig") as f:
            reader = csv.reader(f)
            rows = list(reader)
        if not rows:
            return []
        headers = rows[0]
        data_rows = rows[1:]
    else:
        try:
            import openpyxl
            wb = openpyxl.load_workbook(filepath, data_only=True)
            ws = wb.active
            all_rows = list(ws.iter_rows(values_only=True))
            if not all_rows:
                return []
            headers = [str(c) if c is not None else "" for c in all_rows[0]]
            data_rows = [list(row) for row in all_rows[1:]]
        except ImportError:
            try:
                import pandas as pd
                df = pd.read_excel(filepath)
                headers = list(df.columns)
                data_rows = df.values.tolist()
            except ImportError:
                print(
                    json.dumps({"error": "Install openpyxl or pandas: pip install openpyxl"}),
                    file=sys.stderr,
                )
                sys.exit(1)

    fi = find_col(headers, FEATURE_ALIASES)
    oi = find_col(headers, OUTCOME_ALIASES)
    ci = find_col(headers, CRITERIA_ALIASES)

    if fi is None:
        print(
            json.dumps({"error": f"Cannot find Feature Name column. Headers: {headers}"}),
            file=sys.stderr,
        )
        sys.exit(1)

    results = []
    for row in data_rows:
        def cell(i):
            if i is None or i >= len(row):
                return ""
            v = row[i]
            return "" if v is None else str(v).strip()

        name = cell(fi)
        if not name or name.lower() in ("nan", "none", ""):
            continue

        results.append({
            "feature_name": name,
            "desired_outcome": cell(oi),
            "acceptance_criteria": split_criteria(cell(ci)),
        })

    return results

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(json.dumps({"error": "Usage: parse_excel.py <filepath>"}), file=sys.stderr)
        sys.exit(1)
    features = parse(sys.argv[1])
    print(json.dumps(features, indent=2, ensure_ascii=False))
