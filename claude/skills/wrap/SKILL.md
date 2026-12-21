---
name: wrap
description: End a session so the next one starts fresh with /status instead of `claude --resume`. Writes this session's follow-ups to <project>/.status/next.md (merged with what is there, deduped, capped at 10: over it, the owner decides), a handoff for the next agent in .status/handoff.md when work is half-finished, and questions for the owner to the /status inbox. Works in every project and in plain folders. Use for /wrap, "wrap up", "let's stop here", "end the session", "write a handoff", "what's left for later", and before the owner closes a long session.
argument-hint: "What the next session will be about (optional)"
---

# Wrap

The next session starts with `claude` and `/status`, which shows `next.md` as **Left for later** and points to
`handoff.md` while it is fresh. Resuming a long session drags its whole context along; this replaces that.

**Writes only in the state dir** (`<main checkout>/.status/`, the same as /status, out of git through
`.git/info/exclude`): `next.md`, `handoff.md` (+ `handoff.prev.md`) and `waiting.md`. No commits, no pushes, no
doc edits. If work is uncommitted, say so in the handoff and the reply; committing is the owner's call or the
session's own work, not /wrap's.

Helper: `~/.claude/skills/wrap/wrap.sh` (`prep`, `next`, `handoff`). Four Bash calls at most.

## 1. Look (one call)

```bash
~/.claude/skills/wrap/wrap.sh prep; git status --short 2>/dev/null | head; git log --oneline @{u}.. 2>/dev/null | head; git rev-parse --git-dir >/dev/null 2>&1 && git-tidy-merged 2>&1 | grep -E 'would delete|Summary'
```

The last part is `git-tidy-merged`'s dry run (owner, 2026-12-14): merged branches and worktrees left behind. /wrap
deletes nothing; when it would delete something, that is one `next.md` line ("merged branches to tidy: <names> →
`git-tidy-merged --go`"), which the next session runs first.

## 2. Follow-ups → `next.md` (always)

From your own context: what this session left undone or found for later, that the owner (or a later session)
should pick up. One line each, owner-readable, no jargon he did not use:

```markdown
- 2026-11-20 · <what>: <why it matters, a few words>. → <where to pick it up: PR/issue link, plan § or path>
```

- **Merge with the existing list:** the same item twice → one line (keep the older date, the better wording);
  an item this session finished or that is settled → drop it; unsure whether it is done → keep it.
- **Order:** most important or most blocking first.
- **Cap 10, never by dropping.** Over ten, `wrap.sh next` refuses and writes nothing. Bring the whole list to the
  owner as one question (what is done elsewhere, what a plan or issue already tracks, what merges, or a higher cap);
  never drop an item that still needs doing unasked (owner, 2026-11-25).
- **Only what a session can do without the owner.** Anything that needs him (a go, a grant, a command he runs, a
  chore of his) is an inbox question (step 3), not a line here. Work that needs him only at a later step stays, with
  "asks the owner for <x> when it gets there" (owner, 2026-12-21: two lists blurred when `next.md` held his chores).
- **Not here:** what a plan, issue or STATUS already tracks unless the line adds the pointer the next session needs.
- **Before writing a line, ask why it waits.** No reason (it needs nobody, and nothing blocks it): do it now, or say
  in the reply that it could be done now and why it wasn't.
- **Point to the durable place** (PR, issue, plan §), never to `handoff.md`: the handoff is replaced at the next
  wrap, the list is not, and two files that point at each other drift apart.
- Nothing left for later: still run it with the merged list (it drops done items).

```bash
~/.claude/skills/wrap/wrap.sh next <<'EOF'
- …
EOF
```

## 2b. Slips and corrections → the learning log (trial to 2 Jan 2027)

The safety net for rows the session forgot (see the `learn` skill). One call lists the owner's typed messages:

```bash
~/.claude/skills/learn/learn.py owner-msgs; ~/.claude/skills/learn/learn.py list --since $(date +%F)
```

Each message that corrects you, re-explains a preference or catches a skipped step, plus every slip, wrong claim
or friction you noticed yourself, gets a row (`learn.py add …`) unless today's list already holds it. None: say
`no slips logged` in the reply. Don't argue a correction away; when unsure, log it.

## 3. Questions for the owner → the inbox

A decision, a go, a command for him to run, something to send: the /status inbox procedure (`waiting.md`, at most
7, one line, ~150 characters; see `~/.claude/skills/status/SKILL.md` § The inbox). Append in that shape, with this
session's name from `claude agents`, and ask each question in the reply as the complete block from that section
(at most three; the inbox line is only the index). Inbox full: the question goes in the handoff's open questions
instead, and the reply says so.

## 4. Half-finished → `handoff.md`

Write it when the next agent would otherwise have to reconstruct state: uncommitted or unpushed work, a branch or
PR mid-way, a plan step started, an agent or deploy still running, a decision half-made, or the owner said he will
continue later. Not for finished work: then step 2 is enough, and an old handoff whose thread this session
finished or dropped is retired (`mv handoff.md handoff.prev.md`), so no stale resume point is left lying around.

**One list, one resume point.** `next.md` holds every follow-up; the handoff holds only the half-finished thread's
state and steps and does not repeat a `next.md` line (its Next steps may say "then: .status/next.md").

Content, for an agent that has read nothing of this session (tailor it to the argument, if one was given):

```markdown
# Handoff · <project> · <YYYY-MM-DD HH:MM> · <topic in a few words>

**Goal:** <what this work is for, one or two lines>
**State:** <done / in progress / not started, as facts: branch, last commit, PR, what runs>
**Next steps:** 1. … 2. … (in order; the first one is doable without asking)
**Decisions and gotchas not written anywhere else:** <only what is not in the artifacts below>
**Open questions:** <for the owner: also in the inbox; for the agent: what to find out>
**Artifacts:** <paths and links: plan §, ADR, PR, issue, scratch files, commits; reference, never copy>
**Verify with:** <the command or check that shows it works>
**Suggested skills:** </status first; then e.g. /review-branch, /commit-strategy, a project skill>
```

- **Reference, do not duplicate:** what a plan, ADR, issue, PR, commit or diff says is a link, not a paragraph.
- **Redact secrets:** no keys, tokens, passwords, connection strings or personal data (a name is fine, an email
  address or phone number is not); name where the secret lives instead.
- Under ~60 lines. Scratch files that the next agent needs must not live in a session scratchpad or `/tmp` that a
  reboot clears: name them as such, or say what to regenerate.

```bash
~/.claude/skills/wrap/wrap.sh handoff <<'EOF'
# Handoff · …
EOF
```

## 5. Reply

```markdown
Wrapped: <n> left for later (<n> new, <n> dropped as done); <n> slips logged; <handoff written | no handoff: nothing half-finished>; <n> asked in your inbox (each asked in full below).
<one line per thing he should know before closing: uncommitted work, something still running>
Next time: start fresh with `claude`, then `/status` (not `claude --resume`).
```

Then the reporting block from the status skill (Waiting on you / Running / Done / Parked).
