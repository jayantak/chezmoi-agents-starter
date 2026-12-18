---
name: linear-ticket
description: Write Linear tickets an autonomous agent can pick up and finish cold — no follow-up questions. Use when creating, filing, or drafting a Linear issue, "make a ticket", "file this in Linear", "turn this into a Linear issue", or delegating work to a Linear agent. Harness-neutral: uses whichever Linear tools this harness exposes.
---

<!-- synced from jayantak/dotfiles · agents-source/skills/linear-ticket · edits here are overwritten on the next sync — contribute upstream or here and it is reconciled. -->
# linear-ticket — agent-ready Linear issues

A Linear ticket is a **prompt for a fresh agent that has zero conversation
context.** The bar is: an agent (or a human) can pick it up cold, open a PR, and
know when it is done — without asking a single clarifying question. If the ticket
can't clear that bar, it isn't finished.

This is the ticket-shaped sibling of the `handoff` skill. `handoff` packages
*this* session's live state into a paste-once prompt; `linear-ticket` packages a
*unit of work* into durable tracker state. Same discipline — Goal / Done-when /
scope / pointers / do-not — persisted instead of pasted.

## Where Linear reads from (this decides where you write)

Linear's coding/agent sessions consume, in order of reliability:

1. **The issue description** — the source of truth. Write everything load-bearing
   here.
2. **Workspace/team `guidance`** and a repo-level `skills.md` — standing
   conventions, not per-ticket detail.
3. **Comments and parent/sub-issue hierarchy** — passed as context but **not
   reliable**: comments are editable and may have changed between agent runs.

**Never put a decision, constraint, or acceptance criterion only in a comment.**
If it must survive, it goes in the description. Comments are for discussion, not
spec.

## Linear tools

Tool names below (`list_issues`, `get_issue`, `list_projects`, `get_project`,
`save_issue`, `save_comment`) are the Linear MCP's. Use whichever route this
harness exposes them through: a Linear MCP server or a Linear plugin.

## Step 0 — gather grounding first

**Before drafting anything, scan your prior work and Linear for relevant
context.** A ticket written from thin conversation context invents
its Context and Pointers; a ticket grounded in what already exists points the
picking-up agent at real files, prior decisions, and related tickets — which is
the entire point. Do this even when you think you know the answer; your notes and
the tracker hold context this conversation doesn't.

For a contained ticket, run the two searches below inline. When the topic spans
repos or prior tickets, hand them to one read-only subagent if this harness has
them (default model; it dedupes and scopes, which takes judgment). That is a
native subagent, never the `dispatch` skill. Use a prompt like:

> Find everything relevant to filing a Linear ticket about `<one-line topic>`.
> Search two sources and return a tight synthesis, no raw dumps:
> 1. **Your durable memory** — if you keep a notes/knowledge base, search it
>    (e.g. a docs tree, a wiki, or a notes CLI) and follow any
>    links into matching design/debug/architecture notes. Report: prior decisions,
>    root causes, the canonical files/entrypoints named, related work, and any
>    note worth linking from the ticket. Skip if you have no such store.
> 2. **Linear** — use `list_issues` / `get_issue` / `list_projects` to find
>    existing or adjacent tickets. Report: any duplicate
>    or parent/blocker issue (with its real ID), the right team/project, and the
>    prevailing convention for this area.
> Return: (a) is there already a ticket for this? (b) the parent/blocker IDs and
> target project, (c) 3–6 Context bullets, (d) concrete file Pointers, (e) any
> durable-note links. Flag if the work looks already-done or mis-scoped.

Fold the findings into the template's `## Context`, `## Pointers`, and
`## Scope` blocks, and use the Linear findings to set the project and any
blocker relations. **If the search surfaces an existing ticket for this work, stop and
tell the user** rather than filing a duplicate.

## The description template (this order — it mirrors `handoff`)

```markdown
## Goal
<one sentence: what must be true when this is done>

## Done when
- [ ] <a concrete, checkable acceptance criterion — a behavior, an HTTP response, a test name>
- [ ] <...>
- [ ] Verify: `<the exact command that returns pass/fail>` passes

## Context
<why this exists; the current state; 3–6 bullets max. Paste in any decision that
lives only in a Slack/PR thread — the agent can't follow live links reliably.>

## Pointers
- File / entrypoint: `<path>` — <what to change / the pattern to follow>
- Related: PR #<n> · issue <ID> · doc <url> · [[durable note]]

## Scope / non-goals
- In: <what this ticket covers>
- ⚠ Do NOT: <forbidden paths, e.g. `supabase/migrations/*`> · <don't refactor X> ·
  <don't upgrade deps> · <the rabbit hole a fresh agent falls into>

## Setup (only if not inferable from the repo)
<install/build/test commands, env vars or secrets needed>
```

### Why each block earns its place

- **Goal + Done-when are non-negotiable.** Without a concrete acceptance check the
  agent doesn't know when to stop — it either quits early or explores forever.
  Every "Done when" line must be *checkable*; end with a `Verify:` command
  (test/build/lint) that produces an unambiguous pass or fail. "Improve the API"
  is not a done condition; "GET /foo returns 200 with `{...}` and `yarn test
  foo.spec.ts` passes" is.
- **Context that stands alone.** The agent has none of this conversation. If a
  decision was made in a thread, paste the conclusion — don't link it and hope.
- **Pointers, not a treasure hunt.** Name the file/entrypoint and the pattern to
  copy. "Follow `HotDogWidget.php`" beats making the agent grep for the right
  layer.
- **Scope / Do-NOT is the highest-value block and the most-skipped.** It's the
  sharpest lever against scope creep — unrequested migrations, drive-by refactors,
  touching unrelated files. List forbidden paths explicitly.

## File tickets at the altitude you're confident about

Only create tickets you're confident about. If the shape of a piece of work is
still unknown, **abstract up** to a single broad "design the approach for X"
ticket rather than inventing speculative atomic sub-tasks you'd only rewrite once
design lands. A dependent story that hinges on an open decision gets that decision
as a **blocking design ticket** and stays abstract until it resolves. Premature,
speculative sub-tasks presume un-made decisions and create churn and false
precision — name the unknown, don't guess the decomposition.

## Don't pre-assign; humans stay accountable

Linear's model is deliberate: the **human stays the assignee/accountable owner**
and the agent is added as a **delegate**. There is no per-ticket "agent-only"
label. So:

- Don't bake owner assignments into a ticket's text as if prescriptive — a
  work split (engine vs. data, person A vs. B) is a lens for understanding, not an
  assignment.
- Mark agent-suitability by *ticket shape*, not a magic label: bounded,
  well-specified, verifiable work is agent-ready. Ambiguous/exploratory,
  security-sensitive (auth, PII), prod-incident, or broad-refactor work stays
  human-driven — say so in Scope if it's tempting but out of bounds.
- When `save_issue` assigns the issue to you, pass `"me"`, not your display
  name; a display name can fail to resolve.

## Confirm scope at an approval gate

Before writing to the shared tracker, show the user the drafted ticket(s) —
title + Goal + Done-when + Scope — and get a yes. Filing speculative or
mis-scoped tickets into a team's Linear is expensive to walk back. One broad
story per milestone by default; split only when each split is independently
confident and grabbable.

## Creating the issue

Create with **`save_issue`** — the description is the whole
template above, rendered as Markdown. Then:

- Set the team/project explicitly (`list_projects` / `get_project` to resolve).
- For a blocked dependent, create the blocker first, then reference its real ID
  in the dependent's `## Scope` / relations — never a placeholder.
- Use `save_comment` only for discussion, never for spec (see reliability rule
  above).
- `get_issue` / `list_issues` to read existing state; do not modify a parent
  issue you were only asked to file a child under.

## The meta-signal

If you find yourself re-typing the same operational knowledge into ticket after
ticket (a build gotcha, a stage rule, a repo convention), that knowledge belongs
in a **repo skill** or Linear's `skills.md`/team `guidance` — versioned and
auto-discovered — not copy-pasted into every ticket. A recurring ticket preamble
is a signal to promote it.