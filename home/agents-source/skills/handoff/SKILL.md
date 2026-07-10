---
name: handoff
description: Package current work for a fresh agent session — optionally create a git worktree, then emit a ready-to-paste kickoff prompt with full context. Use when the user says "give me a prompt for a new session", "hand this off", "make a worktree and give me a prompt", "continue this in a new session", or wants to spin up parallel agents on subtasks.
---

<!-- synced from jayantak/dotfiles · agents-source/skills/handoff · edits here are overwritten on the next sync — contribute upstream or here and it is reconciled. -->
# handoff — kickoff prompts for fresh sessions

Produce a prompt the user pastes into a NEW agent session so that agent starts
working immediately without re-deriving context. Optionally set up the workspace
first. The new session has zero context beyond its own SessionStart hooks — the
prompt must stand alone, yet **point at durable state rather than duplicate it.**

## Steps

1. **Workspace.** If the work needs isolation (new branch, parallel to current
   work), create the worktree first (under `<repo>/.worktrees/`):
   `git -C <repo> worktree add .worktrees/<name> -b <branch>`. If the new session
   reuses the current checkout, skip this.
2. **Durable state (optional but recommended).** If you keep a working-memory/session
   system, register the handed-off work there (its own thread/task note) and **update
   the source note's bookmark + pinned constants first** — then the handoff can *point
   at* that note instead of re-inlining every gotcha (see Anti-duplication below). No
   such system? Skip this step and put the load-bearing context directly in the prompt's
   Context block instead.
3. **Emit the kickoff prompt** in ONE fenced code block, using the template below.
4. Keep it tight (aim ~25–40 lines). Never dump transcript; the new agent reads
   pointers, not history.

## The template (this order — it's what works)

```
Resume session `<thread>` (<vault> vault) — read its ## Bookmark + ## Pinned FIRST.
<or, for brand-new work: first line = absolute workspace path to cd to.>

Goal: <one sentence — what this session must achieve>
Done when: <the acceptance check, with concrete numbers/counts/a passing test>

Context (<one clause on branch/PR/tip state>):
- <decision already made / constraint — 5–8 bullets max>
- ⚠ <the gotcha that will bite — the footgun, the awsrun wrapper, the stage rule>
- <current state: what's committed, what's stuck, what's verified-clean>

First action: <the exact first command or edit — copy-pasteable, not "look into X">

Do NOT: <thing already decided against> · <destructive op to avoid> · <the rabbit
hole a fresh agent will fall into> · <the two-things-that-look-alike confusion>

Pointers: session `<thread>` (## <section> has the runbook) · Linear <ID> · PR
#<n> · key file `<path>` · durable note [[<note>]].
```

### Why each block earns its place

- **Goal / Done-when** — without a concrete acceptance check ("recall > 0.328",
  "test returns P ≈ .994", "invocations go non-zero"), the new agent doesn't know
  when to stop. Always quantify.
- **⚠ gotchas inline** — the one or two footguns that waste an hour if unknown
  (an env/creds wrapper, "personal stage only", "real writes not restore"). Mark
  them with ⚠ so they're unmissable. Everything else goes to Pointers.
- **First action = a command, not a task.** "Verify the deploy landed, then probe
  X" beats "investigate the consumer." The first move should need no thought.
- **Do NOT** — the highest-value block and the most-skipped. It fences off decided
  paths, destructive ops (writing a shared stage, `--no-verify`), known rabbit
  holes ("don't re-verify the source, it's proven clean"), and look-alike
  confusions ("this ESM is p-factor 1, NOT the consumer's p-factor 10").
- **Pointers, not prose.** A `## Pinned`/runbook reference beats re-typing the
  runbook. The new session resumes the thread and reads it there.

## Anti-duplication rule

The best handoff is short *because* the session note carries the weight. Before
writing a long Context block, ask: is this already in the session's `## Pinned` or
a `## <runbook>` section? If not, **put it there first**, then the handoff says
"read ## Pinned" and stays lean. Re-inline only the 1–2 ⚠ gotchas and the
Done-when — those must survive even if the note isn't read. A handoff that
duplicates the whole runbook rots the moment the note updates.

## Parallel handoffs

For N parallel agents, emit N prompts, each scoped to a file-disjoint slice, and
include the shared-tree rules in each: diff against the **merge-base**, not a
moving branch ref; stage explicit paths only; commit immediately; `git pull
--rebase` before push; never `git stash`/`clean`; don't touch the other slices'
files.

## After emitting

If a worktree was created, remind: remove it when done (`git -C <repo> worktree
remove .worktrees/<name>` — first check its `node_modules` isn't a symlink into a
sibling). Park or checkpoint the current session so the handoff is recorded in its
work log.