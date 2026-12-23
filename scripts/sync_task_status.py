#!/usr/bin/env python3
"""Copy the Status line of each task file into the last column of its row in the feature's task map.

Usage: python3 scripts/sync_task_status.py
Only rows that have a task file change. A status of "Replaced by ..." is not copied.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
changed = 0
for task_map in sorted(ROOT.glob("docs/features/CLERK-*/CLERK-*-TASKS.md")):
    statuses = {}
    for task in task_map.parent.glob("tasks/CLERK-*-T[0-9][0-9]-*.md"):
        if "-SUB" in task.name:
            continue
        match = re.search(r"^\*\*Status:\*\* (\w+)", task.read_text(), re.M)
        if match:
            statuses[task.name[:13]] = match.group(1)
    lines = task_map.read_text().split("\n")
    for index, line in enumerate(lines):
        row = re.match(r"^\| (CLERK-\d{3}-T\d{2}) \|", line)
        if not row or row.group(1) not in statuses:
            continue
        cells = line.split("|")
        new = statuses[row.group(1)]
        if cells[-2].strip() != new:
            cells[-2] = f" {new} "
            lines[index] = "|".join(cells)
            changed += 1
    task_map.write_text("\n".join(lines))
print(f"{changed} rows updated")
