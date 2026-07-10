---
name: dispatch
description: Dispatch and coordinate parallel worker agents — spawn, fan out, follow up, and monitor them from any shell. Prefers herdr for visible threads but degrades to a portable git-worktree + background-process backend so it never hard-locks to one multiplexer. Use when the user says "dispatch", "fan out", "spawn agents", "farm this out", "run these in parallel", "delegate to N agents", or asks to review/fix multiple PRs at once — AND proactively, even unprompted, the moment a task decomposes into 3+ independent workstreams (batch processing over many items, independent multi-file/multi-package edits, multi-PR review/fix): stop before coding it inline and reach for dispatch.
---

<!-- synced from jayantak/dotfiles · agents-source/skills/dispatch · edits here are overwritten on the next sync — contribute upstream or here and it is reconciled. -->
# dispatch

Turn one intent into N coordinated worker agents, each isolated, each visible, each
addressable — and keep the dispatching agent's own context small enough to survive the
whole run. This is the high-level dispatch layer; it does NOT inherit the `HERDR_ENV=1`
restriction of the low-level `herdr` pane-control skill. Call it from any shell.

## Reach for this BEFORE coding — even unprompted

Do not wait for a magic word. The moment a task decomposes into **3+ independent
workstreams**, stop and invoke this skill instead of starting the work inline in the
main tree:

- batch processing over many items (one worker per item/shard),
- independent multi-file / multi-package edits (one worktree per write target),
- reviewing or fixing multiple PRs at once.

Stay inline only for genuinely single-unit or tightly-coupled work. If you catch
yourself editing product code for a fan-out-shaped task, that is the signal you skipped
this step — revert the stray edit, keep the main tree clean, and dispatch instead.

## The one rule that keeps this from getting fragile

**Parallelize reads. Serialize writes.** Fan out research/review/exploration agents as
wide as you like — they only read, so they cannot collide. For anything that WRITES code,
give each worker its own git worktree + branch and never let two writers touch the same
files. Two agents editing shared state make silent, conflicting decisions (the documented
failure mode of naive multi-agent). The dispatcher plans and synthesizes; it does not let
workers negotiate shared writes mid-flight.

The dispatcher is a **coordinator, not a coder.** It decomposes, spawns, and hands back —
it should almost never write product code itself; if it's tempted to, that work belongs in
a worker.

## Autonomy: spawn and report, then stop

Default behavior after spawning a batch: **confirm each worker started, write the ledger,
report the fleet + how to inspect it, and return control to the user.** Do NOT poll to
completion, synthesize, merge, or reap on your own unless the user explicitly asks in this
request ("wait for them", "synthesize when done", "merge the green ones"). The user steers
from herdr; you are the launcher and bookkeeper, not an unattended factory. This keeps token
cost low and keeps write-integration decisions with a human — the safe side of the
serialize-writes rule.

### One confirmation per batch — then spawn without per-action friction

Get the user's go-ahead **once per batch**, then launch the whole fleet without stopping
again. The friction to eliminate is per-action re-prompting — stalling mid-launch, asking
before each worker — NOT the single human checkpoint on "spawn these N autonomous workers?"
That one confirmation is the seatbelt: workers run with `--dangerously-skip-permissions`
(inherent — they run unattended and cannot answer prompts) and open real PRs, so a human
blesses the batch once before it goes. Do not remove that checkpoint or treat invoking this
skill as standing consent to skip it.

Make the confirmation a yes/no, not a discussion — do the safety work first so the batch is
already well-formed when you present it:

- **Before you ask**, verify the batch is safe to fan out: write-sets are disjoint (no two
  briefs touch the same file), each worker has its own worktree, briefs forbid dependency
  mutation (`do NOT run yarn install` on a shared/symlinked `node_modules`), and each pushes
  to its own namespaced branch — never a shared branch or `main`.
- **Then confirm once:** show the staged fleet (each worker + the branch/PR it will open)
  and ask "spawn these N?" On yes, launch all N, close orphan panes, write the ledger,
  report the fleet, and stop. Do **not** re-ask between workers or per action.

The only other human gate is at **integration/merge** — never auto-merge the resulting PRs
unless the user asked. So a dispatch batch has exactly two human touchpoints: one "spawn?"
before launch and one merge decision after, with nothing in between.

## Backend selection (this is the anti-lock-in part)

Pick the dispatch backend once, at the start, in this order — degrade, never fail:

1. **herdr** — if `herdr` is on PATH and its server is reachable (`herdr agent list`
   succeeds). Preferred: gives user-visible, named, addressable threads. Works whether or
   not `HERDR_ENV=1`.
2. **Claude Code Agent Teams (in-process)** — if the user wants an in-session team and
   `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1`. No multiplexer needed; teammates share a task
   list. (Split-pane mode needs tmux/iTerm2 and is **broken in Ghostty** — never select it
   here; in-process only.)
3. **Portable worktree + background process** — the universal fallback. `git worktree add`
   per write task, launch `claude`/`codex` as a background process per worker, track them
   in the ledger (below). Works in any terminal, no herdr, no tmux.
4. **Native subagents** — for pure read/research fanout where the user doesn't need to see
   or steer the workers, just use the Task/Agent tool. Cheapest; results summarize back
   automatically.

Announce the chosen backend in one line. If herdr is present but the user explicitly wants
"no herdr / portable", honor it and use backend 3.

## The dispatch ledger (dispatcher's externalized memory)

Write one ledger file per dispatch batch and treat it as the source of truth, NOT your
context window. This is what lets you `/clear` the dispatcher mid-run and pick right back up.

Location: your active working-memory dir if you keep one (e.g. a session/task log,
or an `obsidian-memory`-style note if that's your setup), else
`.scratch/dispatch/<batch>.md`. One row per worker:

```
| name | backend | repo | worktree/branch | task (1 line) | handle (pane_id/agent id) | status | read-with |
```

Update the row's `status` when you check on a worker. On resume or after `/clear`, re-read
the ledger instead of re-deriving anything. This is the same trick Anthropic's research
lead uses (save the plan to memory before the window truncates) and the Ralph loop uses
(state lives on disk, context is disposable).

## Keeping the dispatcher lean (context / token refresh)

The dispatcher stays small **structurally**, not by willpower: every worker has its own
context window, so all the heavy exploration/editing happens in transcripts you never see.
You only ever pull back short status reads (`herdr agent read … --lines 80`), never a
worker's full transcript. Enforce that:

- **Never paste a worker's full output into your own context.** Read the tail, extract the
  1–3 lines that matter (verdict, blocker, PR link), write them to the ledger, move on.
- **`/clear` between unrelated dispatch batches.** A fresh dispatcher + the ledger beats a
  long-running one that has accumulated ten workers' worth of status noise.
- **`/compact` proactively at ~60–70% context** if you must stay in one session across a
  batch; auto-compact (~75%) is only a backstop and loses detail.
- Rule of thumb: if you've dispatched a batch, distilled its results to the ledger, and are
  starting something unrelated — clear. The ledger is the continuity; the conversation is not.

## Repo & context resolution

Resolve the target repo in this order (never hardcode a path):

1. Explicit path in the request.
2. Repo name/alias → `rig repos path <query>` (canonical `~/src/<host>/<owner>/<repo>`).
3. Cwd, when it's clearly the intended repo.
4. For research/notes-only work, resolve the target dir directly (if you keep a notes
   or memory CLI, e.g. `obsidian-memory path <name>`) — do NOT create a git worktree for
   research work; start the agent directly there.

Before dispatching into another repo on disk, make sure it's current
(`git -C <path> status`, then pull if clean) unless told to use the working copy as-is.

## Harness launch (which binary, which flags)

- Default harness: **Claude**, launched `claude --dangerously-skip-permissions` (auto mode
  so background workers don't stall on prompts you'll never see).
- Do **not** add `--dangerously-bypass-hook-trust`: current builds reject it and the pane
  exits instantly. If a spawned pane dies within seconds, that's the usual cause — relaunch
  without it.
- Codex, only when asked: `codex --dangerously-bypass-approvals-and-sandbox
  --ask-for-approval never --sandbox danger-full-access`.

## Dispatch workflow — herdr backend

For each independent WRITE task, one worktree/thread:

```bash
# 1. one worktree per task, grouped under the repo's workspace
herdr worktree create --cwd "$REPO" --branch dispatch/<slug> --label <agent-name> --no-focus --json
#    parse: worktree path, workspace id, and result.root_pane.pane_id (you close it in step 4)

# 2. prime the worktree BEFORE starting the agent (see "Worktree priming")

# 3. start the named agent IN that worktree, grouped by --workspace
herdr agent start <agent-name> --cwd "$WT" --workspace <workspace-id> --no-focus -- \
  claude --dangerously-skip-permissions "<self-contained prompt>"
#    capture the pane_id from the JSON — that's the durable monitoring handle

# 4. close the orphan root pane so the agent is alone and full-width
herdr pane close <root-pane-id>

# 5. verify grouping: the workspace_id in the agent pane id must match the worktree's
#    workspace id. Mismatch = it spawned a stray ungrouped workspace; close it, relaunch
#    with the correct --workspace.
```

`--workspace` is required, not optional: it nests the thread under its repo in the sidebar.
If `worktree create`'s JSON lacks a usable workspace id, recover it with
`herdr worktree list --cwd "$REPO" --json` (match on path) or `herdr worktree open`.

**Layout:** one **tab** per agent by default (a full-width thread). Only split into panes
when the user asks to see them together; then tile into a near-square grid
(`cols = ceil(sqrt(N))`), never a single ever-thinner column. For same-workspace fanout,
pre-create a tab per agent (`herdr tab create --workspace <id> --label <name> --no-focus`,
parse `result.tab.tab_id`, pass `--tab`).

### The orphan root pane

`herdr worktree create` always spawns a default shell pane (`result.root_pane`);
`herdr agent start` opens a *second* pane beside it rather than reusing it. Left alone every
dispatch leaves a dead shell (often showing `direnv: .envrc is blocked` — a red herring,
not the real problem). After `agent start`, close the root pane by its captured id. Only the
root pane, never the agent pane, never the last pane in a workspace.

### Worktree priming (or the worker runs on the wrong toolchain)

A fresh git worktree is broken two ways for repos using direnv/devbox (e.g. flo
`web-monorepo`): (1) direnv approval is keyed by path+hash so the new path is blocked;
(2) gitignored local env files (`.env`, `.env.local`) aren't carried into a worktree, and
devbox aborts without them, silently dropping to system node/pnpm. Only prime when the
source repo's `.envrc` is already trusted:

```bash
if [ -f "$REPO/.envrc" ] && (cd "$REPO" && direnv status | grep -q "Found RC allowed"); then
  for f in .env .env.local; do
    [ -f "$REPO/$f" ] && [ ! -e "$WT/$f" ] && cp "$REPO/$f" "$WT/$f"
  done
  direnv allow "$WT"
  direnv exec "$WT" true    # optional pre-warm so the agent's first shell isn't slow
fi
```

Verify the toolchain resolves into the worktree, not system:
`direnv exec "$WT" bash -c 'command -v node'` should point at `$WT/.devbox/...`. If the repo
has no `.envrc`, or for vault/research work, skip silently.

## Dispatch workflow — portable backend (no herdr)

```bash
REPO="$(rig repos path <query>)"
WT="$REPO/../.worktrees/<slug>"          # or wherever you keep them
git -C "$REPO" worktree add -b dispatch/<slug> "$WT"
# prime env as above, then:
( cd "$WT" && claude --dangerously-skip-permissions -p "<self-contained prompt>" \
    > "$LEDGER_DIR/<name>.log" 2>&1 & echo "$! <name>" >> "$LEDGER_DIR/pids" )
```

Record name/pid/worktree/branch/logfile in the ledger. Monitor by tailing the logfile;
"follow up" is a fresh `claude -p` invocation in the same worktree (or an interactive
attach). This is the everywhere-works path — no multiplexer, no tmux, no herdr.

For read-only fanout with no need to watch the workers, skip all of this and use the Task
tool (native subagents) — they return condensed summaries automatically.

## Waiting & follow-up

Confirm the worker started; do NOT block on completion unless asked.

```bash
herdr agent wait <agent-name> --status working --timeout 30000   # herdr backend
herdr agent read <agent-name> --source recent-unwrapped --lines 80
herdr agent send <agent-name> "<follow-up>"     # durable handle = the name
herdr agent focus <agent-name>
```

If `agent … <name>` returns `agent_not_found`, the state hook is stale — fall back to the
`pane_id` from `agent start` (`herdr pane read <pane-id> …`). A pane that vanishes seconds
after launch = the CLI exited immediately (usually an unsupported flag — retry without it).

## PR review/fix fanout (canonical read-then-maybe-write example)

`dispatch: review PRs 4370, 4371, 4372`:

- One worktree/thread per PR, own tab, named `review-pr-<n>`.
- Prompt each worker: check out the PR branch (fall back to `gh pr checkout`/fetch),
  **review only and report findings** — unless the user also asked for fixes, in which case
  allow edit/commit/push/PR update.
- After they finish, pull each worker's verdict tail, write the one-line summary to the
  ledger, and synthesize across all of them yourself. Don't paste three full reviews into
  your context.

## Prompt shape (self-contained, like a fresh thread)

Every worker prompt must stand alone — the worker does NOT see your conversation. Include:
repo/context path · exact task · relevant PR/branch/file names · whether it's read-only or
may edit/commit/push · any user overrides (skipped checks) · the expected final report.

## Integration with memory & sessions

- Log every dispatch batch into your working-memory ledger (a per-task session log, if
  you keep one) so the fleet survives a `/clear` and shows up on resume.
- At a stopping point, distill durable worker results (a root cause found, a decision, a
  shipped PR) into whatever durable memory you keep — don't let them live only in worker
  transcripts that get cleaned up.

## Lifecycle & cleanup

Never close/remove worktrees or workspaces unless asked. When the user says "reap"/"clean
up dispatch": for each finished, merged-or-abandoned worker, `herdr worktree remove
--workspace <id>` (herdr) or `git worktree remove <path>` + delete the branch (portable),
then clear its ledger row. Confirm before removing anything with uncommitted changes.

## When NOT to dispatch

- The task is sequential, or all steps share one evolving context → one agent is better.
- The work is small enough that coordination overhead > the parallelism win.
- Multiple workers would need to write the same files → serialize it, or split the files.
- You just want a second opinion → a single review subagent, not a fleet.