#!/usr/bin/env python3
"""Runs a local coder or reviewer model on one task file. See docs/project/supervising-code-agents.md.

Usage:
    python3 scripts/agent_runner.py run    <task.md>   # baseline, coder, checks, reviewer
    python3 scripts/agent_runner.py code   <task.md>   # baseline, coder, checks
    python3 scripts/agent_runner.py check  <task.md>   # checks only (after a minor fix)
    python3 scripts/agent_runner.py review <task.md>   # reviewer only

Each task file needs a **Files:** line and a **Tests:** line with backticked values.
Records go to .runs/<task file name>/. The script prints only a short summary.
"""

import hashlib
import json
import re
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PACKAGE = ROOT / "ClerkKit"
RUNS = ROOT / ".runs"
OLLAMA = "http://localhost:11434/api/chat"
MODEL = "qwen3-coder:30b"
OPTIONS = {"num_ctx": 65536, "temperature": 0.2}
CODER_LIMITS = {"seconds": 15 * 60, "calls": 80}
REVIEWER_LIMITS = {"seconds": 15 * 60, "calls": 40}
TOOL_OUTPUT_CAP = 12000
WATCHED = ["ClerkKit/Sources", "ClerkKit/Tests", "ClerkKit/Package.swift", "CHANGELOG.md"]

DROPPED_FIELDS = (
    "Status", "Feature", "Type", "Covers", "Automates", "Depends on", "Estimate",
    "Tier", "Patterns", "Ready check", "Parent",
)


# ---------- task file ----------

def read_task(path):
    text = Path(path).read_text()
    files = field_values(text, "Files")
    tests = field_values(text, "Tests")
    if not files or not tests:
        sys.exit(f"{path}: needs a **Files:** line and a **Tests:** line with backticked values.")
    test_sources = "\n".join(f.read_text() for f in (ROOT / "ClerkKit" / "Tests").rglob("*.swift"))
    missing = [t for t in tests if not re.search(rf"func {re.escape(t)}\(|struct {re.escape(t)}\b", test_sources)]
    if missing:
        sys.exit(f"{path}: **Tests:** names no test or suite: {', '.join(missing)}")
    return text, files, tests


def field_values(text, name):
    match = re.search(rf"^\*\*{re.escape(name)}:\*\*(.*)$", text, re.MULTILINE)
    return re.findall(r"`([^`]+)`", match.group(1)) if match else []


def trim_task(text):
    """Drops planning lines and source tags that the models do not need."""
    lines = []
    for line in text.splitlines():
        if any(line.startswith(f"**{field}:**") for field in DROPPED_FIELDS):
            continue
        lines.append(re.sub(r"\s*\[src:[^\]]*\]", "", line))
    return re.sub(r"\n{3,}", "\n\n", "\n".join(lines)).strip() + "\n"


# ---------- files and safety ----------

def project_path(relative):
    path = (ROOT / relative).resolve()
    if ROOT not in path.parents and path != ROOT:
        raise ValueError(f"{relative} is outside the project")
    if ".git" in path.relative_to(ROOT).parts:
        raise ValueError(f"{relative} is not readable")
    return path


def snapshot():
    """Hashes each watched file, so the runner can see what changed."""
    hashes = {}
    for entry in WATCHED:
        base = ROOT / entry
        paths = [base] if base.is_file() else [p for p in base.rglob("*") if p.is_file()]
        for path in paths:
            if ".build" in path.parts or path.name == ".DS_Store":
                continue
            hashes[str(path.relative_to(ROOT))] = hashlib.sha1(path.read_bytes()).hexdigest()
    return hashes


def changed_files(before, after):
    return sorted(p for p in set(before) | set(after) if before.get(p) != after.get(p))


# ---------- checks ----------

ANSI = re.compile(r"\x1b\[[0-9;]*m")


def run(command, cwd=PACKAGE, seconds=900):
    try:
        done = subprocess.run(command, cwd=cwd, capture_output=True, text=True, timeout=seconds)
        return done.returncode, ANSI.sub("", done.stdout + done.stderr)
    except subprocess.TimeoutExpired:
        return 124, f"timed out after {seconds} s"


def build():
    code, output = run(["swift", "build", "--build-tests"])
    errors = [line.replace(str(ROOT) + "/", "") for line in output.splitlines()
              if ": error:" in line and not line.startswith("error: SwiftCompile")]
    if code != 0 and not errors:
        errors = [line for line in output.splitlines() if "error" in line.lower()][:20]
    return code == 0, errors


def test_results(filter_text=""):
    """Runs the tests. Returns {name: passed} for each test and suite, and the failure lines."""
    command = ["swift", "test", "--skip-build"]
    if filter_text:
        command += ["--filter", re.escape(filter_text)]
    _, output = run(command)
    results = {}
    failures = []
    for line in output.splitlines():
        match = re.search(r"([✔✘]) (?:Test|Suite) (\S+?)(?:\(\))? (passed|failed)", line)
        if match:
            results[match.group(2)] = match.group(3) == "passed"
        if "✘" in line and "recorded an issue" in line:
            failures.append(line.strip())
    if "Fatal error" in output or "crashed" in output.lower():
        failures.append("The test run crashed.")
    return results, list(dict.fromkeys(failures))


def lint(files):
    swift = [str(ROOT / f) for f in files if f.endswith(".swift") and (ROOT / f).exists()]
    if not swift:
        return True, [], []
    _, output = run(["swiftlint", "lint", "--quiet", *swift])
    lines = [line.replace(str(ROOT) + "/", "") for line in output.splitlines()]
    errors = [line for line in lines if ": error:" in line]
    warnings = [line for line in lines if ": warning:" in line]
    return not errors, errors, warnings


def run_checks(task_id, files, tests, before_hashes):
    built, build_errors = build()
    results, failures = test_results() if built else ({}, [])
    baseline = load_json(RUNS / task_id / "baseline.json", {})
    # A crash elsewhere (such as another task's stub) stops the run before some tests report.
    # Run each target test that gave no result once more on its own.
    for name in tests:
        if built and name not in results:
            alone, alone_failures = test_results(name)
            results.update(alone)
            failures += alone_failures
    target = {name: results.get(name, False) for name in tests}
    newly_broken = sorted(n for n, ok in baseline.items() if ok and not results.get(n, False))
    changed = changed_files(before_hashes, snapshot())
    lint_ok, lint_errors, lint_warnings = lint(changed)
    failures = [line for line in failures
                if any(f"{name}.swift" in line or f"Test {name}(" in line for name in tests + newly_broken)]
    outside = [f for f in changed if f not in files]
    record = {
        "build": built,
        "build_errors": build_errors[:20],
        "target_tests": target,
        "newly_broken": newly_broken,
        "failures": failures[:20],
        "lint": lint_ok,
        "lint_errors": lint_errors[:20],
        "lint_warnings": lint_warnings[:20],
        "changed_files": changed,
        "changed_outside_files": outside,
        "test_file_changed": any("/Tests/" in f for f in changed),
    }
    record["checks_pass"] = (
        built and all(target.values()) and not newly_broken and lint_ok
        and not outside and not record["test_file_changed"]
    )
    return record


# ---------- model loop ----------

TOOLS = {
    "read_file": ("Returns the text of a file. Path relative to the project folder.", {"path": "string"}),
    "list_dir": ("Lists the files and folders in a folder of the project.", {"path": "string"}),
    "write_file": ("Replaces the whole file with content.", {"path": "string", "content": "string"}),
    "run_tests": ("Builds the package and runs the tests whose names contain filter. "
                  "An empty filter runs all tests.", {"filter": "string"}),
    "git_diff": ("Returns the changes since the task started.", {}),
}


def tool_schema(names):
    schema = []
    for name in names:
        description, params = TOOLS[name]
        schema.append({"type": "function", "function": {
            "name": name, "description": description,
            "parameters": {"type": "object", "required": list(params),
                           "properties": {k: {"type": v} for k, v in params.items()}},
        }})
    return schema


def call_tool(name, args, allowed_writes):
    try:
        if name == "read_file":
            return project_path(args["path"]).read_text()
        if name == "list_dir":
            path = project_path(args.get("path", "."))
            return "\n".join(sorted(p.name + ("/" if p.is_dir() else "") for p in path.iterdir()
                                    if p.name not in (".build", ".git", ".DS_Store")))
        if name == "write_file":
            relative = str(project_path(args["path"]).relative_to(ROOT))
            if relative not in allowed_writes:
                return f"Refused: {relative} is not on the task's Files line."
            content = args["content"]
            (ROOT / relative).write_text(content if content.endswith("\n") else content + "\n")
            return f"Wrote {relative}."
        if name == "run_tests":
            built, errors = build()
            if not built:
                return "Build failed:\n" + "\n".join(errors[:30])
            results, failures = test_results(args.get("filter", ""))
            failed = [n for n, ok in results.items() if not ok]
            summary = f"{len(results) - len(failed)} passed, {len(failed)} failed."
            _, lint_errors, _ = lint(sorted(allowed_writes))
            if lint_errors:
                summary += "\nLint errors (the task fails until they are fixed):\n" + "\n".join(lint_errors[:20])
            return summary + ("\n" + "\n".join(failures[:40]) if failures else "")
        if name == "git_diff":
            _, diff = run(["git", "diff", "HEAD"], cwd=ROOT)
            _, untracked = run(["git", "ls-files", "--others", "--exclude-standard"], cwd=ROOT)
            return diff + ("\nNew files:\n" + untracked if untracked.strip() else "")
        return f"Unknown tool {name}."
    except Exception as error:  # A tool error goes back to the model, not up.
        return f"Error: {error}"


def chat(messages, tools, seconds):
    body = json.dumps({"model": MODEL, "messages": messages, "tools": tools,
                       "stream": False, "options": OPTIONS}).encode()
    request = urllib.request.Request(OLLAMA, body, {"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=max(seconds, 1)) as response:
        return json.load(response)["message"]


def agent(task_id, role, system, user, tool_names, limits, allowed_writes=(), messages=None):
    messages = messages or [{"role": "system", "content": system}, {"role": "user", "content": user}]
    transcript = RUNS / task_id / f"{role}-transcript.jsonl"
    start, calls, finished, answer = time.time(), 0, False, ""
    # Owner rule, 2026-12-23: the same answer or the same file content twice is a fail.
    seen_texts, seen_writes, repeated = set(), set(), False
    while True:
        left = limits["seconds"] - (time.time() - start)
        if left <= 0 or calls >= limits["calls"]:
            break
        try:
            message = chat(messages, tool_schema(tool_names), left)
        except Exception as error:
            answer = f"Model call failed: {error}"
            break
        messages.append(message)
        with transcript.open("a") as log:
            log.write(json.dumps(message)[:20000] + "\n")
        tool_calls = message.get("tool_calls") or []
        text = (message.get("content") or "").strip()
        if len(text) > 80:
            if text in seen_texts:
                repeated, answer = True, "Stopped: the coder gave the same answer twice."
                break
            seen_texts.add(text)
        if not tool_calls:
            finished, answer = True, message.get("content", "").strip()
            break
        for tool_call in tool_calls:
            calls += 1
            function = tool_call["function"]
            args = function.get("arguments") or {}
            if isinstance(args, str):
                args = json.loads(args or "{}")
            if function["name"] == "write_file":
                key = (args.get("path", ""), hashlib.sha256(args.get("content", "").encode()).hexdigest())
                if key in seen_writes:
                    repeated, answer = True, "Stopped: the coder wrote the same file content twice."
                    break
                seen_writes.add(key)
            if function["name"] in tool_names:
                result = call_tool(function["name"], args, allowed_writes)
            else:
                result = f"Refused: you have no tool {function['name']}. Your tools: {', '.join(tool_names)}."
            if len(result) > TOOL_OUTPUT_CAP:
                result = result[:TOOL_OUTPUT_CAP] + "\n[cut off]"
            messages.append({"role": "tool", "tool_name": function["name"], "content": result})
        if repeated:
            break
    return {"finished": finished, "repeated": repeated, "tool_calls": calls,
            "minutes": round((time.time() - start) / 60, 1), "answer": answer, "messages": messages}


# ---------- commands ----------

def load_json(path, default):
    return json.loads(path.read_text()) if path.exists() else default


def save_json(path, value):
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n")


def instructions(name):
    return (ROOT / "docs/project" / name).read_text()


def baseline(task_id):
    built, errors = build()
    results, _ = test_results() if built else ({}, [])
    save_json(RUNS / task_id / "baseline.json", results)
    save_json(RUNS / task_id / "start-hashes.json", snapshot())
    return built, errors


def command_code(task_path, task_id):
    text, files, tests = read_task(task_path)
    built, errors = baseline(task_id)
    if not built:
        sys.exit("The package does not build before the run:\n" + "\n".join(errors[:10]))
    user = "Task:\n\n" + trim_task(text)
    result = agent(task_id, "coder", instructions("coder-instructions.md"), user,
                   ["read_file", "list_dir", "write_file", "run_tests"], CODER_LIMITS, files)
    save_json(RUNS / task_id / "coder.json", {k: v for k, v in result.items() if k != "messages"})
    return command_check(task_path, task_id, result)


def command_check(task_path, task_id, coder=None):
    _, files, tests = read_task(task_path)
    coder = coder or load_json(RUNS / task_id / "coder.json", {"finished": True})
    record = run_checks(task_id, files, tests, load_json(RUNS / task_id / "start-hashes.json", {}))
    record["coder_finished"] = coder.get("finished", False)
    record["coder_repeated"] = coder.get("repeated", False)
    record["checks_pass"] = record["checks_pass"] and record["coder_finished"]
    save_json(RUNS / task_id / "record.json", record)
    return record


def command_review(task_path, task_id):
    text, _, _ = read_task(task_path)
    record = load_json(RUNS / task_id / "record.json", {})
    user = ("Task:\n\n" + trim_task(text)
            + "\nChanged files:\n" + "\n".join(record.get("changed_files", []))
            + "\n\nCheck results:\n" + json.dumps({k: v for k, v in record.items() if k != "changed_files"},
                                                 indent=2, ensure_ascii=False))
    result = agent(task_id, "reviewer", instructions("reviewer-instructions.md"), user,
                   ["read_file", "list_dir", "git_diff"], REVIEWER_LIMITS)
    verdict, lines = parse_review(result["answer"])
    if verdict == "unreadable" and result["finished"]:
        again = result["messages"] + [{"role": "user", "content": FORMAT_REMINDER}]
        result = agent(task_id, "reviewer", "", "", ["read_file", "list_dir", "git_diff"],
                       {"seconds": 5 * 60, "calls": 5}, messages=again)
        verdict, lines = parse_review(result["answer"])
    review = "\n".join([verdict] + lines)
    (RUNS / task_id / "review.md").write_text(review + "\n")
    return verdict, lines


FORMAT_REMINDER = (
    "Answer again in the required form and nothing else. Line 1: one word, pass, minor, or broken. "
    "Then at most 10 lines, each `<file>:<line> | <requirement or rule> | <what is wrong>`."
)


def parse_review(answer):
    lines = [line.strip() for line in answer.strip().strip("`").splitlines() if line.strip().strip("`")]
    verdict = lines[0].strip("*: ").lower() if lines else "none"
    if verdict not in ("pass", "minor", "broken"):
        return "unreadable", lines[:10]
    return verdict, lines[1:11]


def summary(record):
    out = [f"checks: {'PASS' if record['checks_pass'] else 'FAIL'}",
           f"coder finished: {record['coder_finished']}" + (" (stopped: it repeated itself)" if record.get("coder_repeated") else ""),
           f"build: {record['build']}",
           f"target tests: {record['target_tests']}",
           f"changed: {', '.join(record['changed_files']) or 'none'}"]
    for key in ("build_errors", "newly_broken", "failures", "lint_errors",
                "changed_outside_files"):
        if record.get(key):
            out.append(f"{key}: " + "\n  ".join([""] + [str(x) for x in record[key][:8]]))
    if record.get("lint_warnings"):
        out.append(f"lint warnings: {len(record['lint_warnings'])}")
    if record.get("test_file_changed"):
        out.append("TEST FILE CHANGED")
    return "\n".join(out)


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in ("run", "code", "check", "review"):
        sys.exit(__doc__)
    command, task_path = sys.argv[1], Path(sys.argv[2]).resolve()
    task_id = task_path.stem
    (RUNS / task_id).mkdir(parents=True, exist_ok=True)
    record = None
    if command in ("run", "code"):
        record = command_code(task_path, task_id)
        print(summary(record))
    if command == "check":
        record = command_check(task_path, task_id)
        print(summary(record))
    if command in ("run", "review"):
        verdict, issues = command_review(task_path, task_id)
        print(f"review: {verdict}")
        for issue in issues:
            print(f"  {issue}")
    sys.exit(0 if record is None or record["checks_pass"] else 1)


if __name__ == "__main__":
    main()
