---
name: learn
description: Log a slip, a wrong claim, a model-behaviour problem, tool or Claude Code friction, a near-miss or an improvement idea to the cross-project learning log, in one command. Use the moment the owner corrects you ("no, that's wrong", "you skipped…", "I already told you…"), when you catch your own slip or wrong claim, when a tool or Claude Code itself gets in the way, or on /learn. Not for code defects a review found: those go in the project's findings log.
argument-hint: "What happened (optional)"
---

# Learn

One append-only log for every project: `~/projects/meta/overview/learning-log.jsonl`. The monthly review
reads it next to the transcript rating and turns patterns into a methodology change, a project rule, a check or
SendFeedback (Claude Code product issues). Trial 7 Dec 2026 to the 2 Jan 2027 review; plan:
`~/projects/meta/overview/plans/2026-12-07-learning-log.md`.

**What counts as a row** (owner, 7 Dec 2026, tentative; refined if the log fills with noise):
- **every correction by the owner**, however small: they are the trial's yardstick, so never filter them;
- **your own catch** only when it reached the owner, cost rework, or touched data or security; a typo you fixed
  before anyone saw it is not a row.

**Rows are events, not lessons.** Write what happened in this case; put your guess at the general fix in
`--prevent`. Generalizing is the monthly review's job, where counts across projects tell a pattern from a
one-off.

**Write the row when you notice it, not later.** One Bash call, then carry on with the work:

```bash
~/.claude/skills/learn/learn.py add <class> "<what, one or two sentences, in domain terms>" \
  --evidence "<file, PR, issue, or the owner's own words quoted>" \
  --noticed-by owner|agent|review \
  --prevent "<what would have prevented it; a check beats a rule in prose>"
```

| class | when |
|---|---|
| `process-slip` | a ritual of the way of working skipped (no issue, no review, row not moved, …) |
| `wrong-claim` | something stated as fact that was wrong, by you or relayed from a sub-agent |
| `model-behaviour` | overreach, stopping short, over-caution, asking what a rule already decides |
| `tool-friction` | a tool, hook, script or Claude Code itself in the way; name the version or error |
| `near-miss` | data or security, caught before harm |
| `improvement-idea` | a better way, noticed in passing |

- The project and date fill themselves in; the session id is recorded so the review can find the transcript.
- **The owner's correction counts even when he is mild about it.** Log it as `noticed_by owner`; don't argue
  the row down to nothing. Your own catch is `agent`; a review agent's is `review`.
- Not here: code defects a review found or missed (the project's `docs/reviews/findings-log.jsonl`); decisions
  (the effort's decisions log).
- Don't mention the row in your report unless asked; one line `Logged: <class>` at most.

Other commands: `learn.py owner-msgs` (this session's typed owner messages, for /wrap), `learn.py list
[--since 2026-12-07] [--project X]` (rows and counts, for the monthly review).
