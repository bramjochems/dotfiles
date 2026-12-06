#!/usr/bin/env python3
"""learn.py: the learning log, one append-only JSONL for all projects (trial 7 Dec 2026 to 2 Jan 2027).

  learn.py add <class> "<what>" --evidence E --noticed-by owner|agent|review --prevent P [--project X] [--date D]
  learn.py owner-msgs        this session's typed owner messages, numbered and cut short, for /wrap to scan
  learn.py list [--since YYYY-MM-DD] [--project X]   rows, then counts by class and project (monthly review)

The log: ~/projects/meta/overview/learning-log.jsonl (override LEARNING_LOG). Code-review defects do not
go here: they stay in each project's docs/reviews/findings-log.jsonl.
"""
import argparse, datetime as dt, fcntl, json, os, subprocess, sys
from collections import Counter
from pathlib import Path

LOG = Path(os.environ.get("LEARNING_LOG", Path.home() / "projects/meta/overview/learning-log.jsonl"))
CLASSES = {
    "process-slip": "a ritual of the way of working skipped",
    "wrong-claim": "something stated as fact that was wrong",
    "model-behaviour": "overreach, stopping short, over-caution",
    "tool-friction": "a tool, the harness or Claude Code itself in the way",
    "near-miss": "data or security, caught before harm",
    "improvement-idea": "a better way, noticed in passing",
}
NOTICED = ("owner", "agent", "review")


def project_name():
    """The main checkout's folder name (a worktree maps to its main repo), else the folder's own name."""
    try:
        common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"],
                                capture_output=True, text=True, check=True).stdout.strip()
        return Path(common).parent.name
    except Exception:
        return Path.cwd().name


def own_session():
    """(sessionId, transcript path) of the Claude session this runs under: the nearest ancestor named claude."""
    pid, claude_pid = os.getpid(), None
    for _ in range(10):
        try:
            stat = Path(f"/proc/{pid}/stat").read_text()
            pid = int(stat.rsplit(")", 1)[1].split()[1])
            if pid <= 1:
                break
            if Path(f"/proc/{pid}/comm").read_text().strip() == "claude":
                claude_pid = pid
                break
        except Exception:
            break
    sid = None
    if claude_pid:
        try:
            agents = json.loads(subprocess.run(["claude", "agents", "--json"], capture_output=True,
                                               text=True, timeout=10).stdout or "[]")
            sid = next((a.get("sessionId") for a in agents if a.get("pid") == claude_pid), None)
        except Exception:
            pass
    root = Path.home() / ".claude/projects"
    if sid:
        hit = next(root.glob(f"*/{sid}.jsonl"), None)
        if hit:
            return sid, hit
    # Fallback: the newest transcript in this folder's project dir.
    key = str(Path.cwd()).replace("/", "-")
    for k in (key, key.replace(".", "-")):
        files = sorted((root / k).glob("*.jsonl"), key=lambda f: f.stat().st_mtime, reverse=True)
        if files:
            return files[0].stem, files[0]
    return sid, None


def cmd_add(a):
    if a.cls not in CLASSES:
        sys.exit(f"unknown class {a.cls!r}; one of: " + ", ".join(CLASSES))
    for name in ("what", "evidence", "prevent"):
        if not getattr(a, name).strip():
            sys.exit(f"{name} is required and may not be empty")
    row = {
        "date": a.date or dt.date.today().isoformat(),
        "project": a.project or project_name(),
        "class": a.cls,
        "what": a.what.strip(),
        "evidence": a.evidence.strip(),
        "noticed_by": a.noticed_by,
        "would_have_prevented": a.prevent.strip(),
    }
    sid = a.session if a.session is not None else own_session()[0]
    if sid and sid != "none":
        row["session"] = sid
    LOG.parent.mkdir(parents=True, exist_ok=True)
    with open(LOG, "a") as f:  # sessions in several projects append at once
        fcntl.flock(f, fcntl.LOCK_EX)
        f.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(f"logged {row['class']} · {row['project']} → {LOG}")


def text_of(content):
    if isinstance(content, str):
        return content
    if any(c.get("type") == "tool_result" for c in content):
        return None
    return "\n".join(c.get("text", "") for c in content if c.get("type") == "text") or None


def cmd_owner_msgs(a):
    sid, path = own_session()
    if not path:
        sys.exit("no transcript found for this session")
    n = 0
    for line in path.open():
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if e.get("type") == "queue-operation" and e.get("operation") == "enqueue":
            t = e.get("content")  # typed while the agent was working
            t = t if isinstance(t, str) else text_of(t or [])
        elif e.get("type") == "user" and not e.get("isMeta") and not e.get("isSidechain"):
            t = text_of(e.get("message", {}).get("content", ""))
        else:
            continue
        if t and "<command-name>" in t:  # a slash command: show it as typed
            name = t.split("<command-name>", 1)[1].split("<", 1)[0]
            args = t.split("<command-args>", 1)[1].split("<", 1)[0] if "<command-args>" in t else ""
            t = f"{name} {args}".strip()
        if not t or t.lstrip().startswith(("<task-notification", "<local-command", "<system-reminder")):
            continue
        n += 1
        t = " ".join(t.split())
        print(f"{n}. {e.get('timestamp', '')[:16]} {t[:a.width]}{'…' if len(t) > a.width else ''}")
    if not n:
        print("(no typed owner messages in this session)")


def cmd_list(a):
    rows = []
    if LOG.exists():
        for line in LOG.open():
            if line.strip():
                r = json.loads(line)
                if (not a.since or r["date"] >= a.since) and (not a.project or r["project"] == a.project):
                    rows.append(r)
    for r in rows:
        print(f"{r['date']} · {r['project']} · {r['class']} · {r['noticed_by']} · {r['what']}")
    print(f"\n{len(rows)} rows · by class: " + ", ".join(f"{k} {v}" for k, v in Counter(r['class'] for r in rows).most_common()))
    print("by project: " + ", ".join(f"{k} {v}" for k, v in Counter(r['project'] for r in rows).most_common()))
    print("noticed by: " + ", ".join(f"{k} {v}" for k, v in Counter(r['noticed_by'] for r in rows).most_common()))


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
sub = p.add_subparsers(dest="cmd", required=True)
s = sub.add_parser("add")
s.add_argument("cls", metavar="class", help=", ".join(CLASSES))
s.add_argument("what")
s.add_argument("--evidence", required=True)
s.add_argument("--noticed-by", required=True, choices=NOTICED)
s.add_argument("--prevent", required=True, help="what would have prevented it (a check beats prose)")
s.add_argument("--project"); s.add_argument("--date")
s.add_argument("--session", help="a session id, or none; default: this session")
s.set_defaults(fn=cmd_add)
s = sub.add_parser("owner-msgs"); s.add_argument("--width", type=int, default=240); s.set_defaults(fn=cmd_owner_msgs)
s = sub.add_parser("list"); s.add_argument("--since"); s.add_argument("--project"); s.set_defaults(fn=cmd_list)
a = p.parse_args()
a.fn(a)
