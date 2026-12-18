---
name: stack
description: |
  Standard tool for managing stacked PRs/MRs. Use the local squash-safe `stack`
  CLI to inspect, track, sync, merge, document, or undo stacked pull requests /
  merge requests in squash-merge repos (GitHub via `gh`, GitLab via `glab`).
  Trigger on "stack", "stacked PR", "stacked MR", "restack", "sync the stack",
  "merge the stack". Prefer this over GitHub's `gh stack` for this workflow.
---

<!-- synced from jayantak/dotfiles · agents-source/skills/stack · edits here are overwritten on the next sync — contribute upstream or here and it is reconciled. -->
# Stack

Run `stack skill` and follow what it prints. It is the upstream guide shipped
with the installed CLI, so it tracks that version's subcommands and flags;
`stack <subcommand> --help` covers the rest. If `stack` is missing, install the
npm package `@kitlangton/stack` with your usual tool manager, plus an
authenticated `gh` (GitHub) or `glab` (GitLab).

Local rules on top of the upstream guide:

- Edit and commit with plain `git`; `stack` only records, inspects, syncs,
  merges, and undoes stack intent.
- `stack sync` and `stack merge` are dry runs; read the preview before adding
  `--apply`.
- Repos that merge through PR review: merging (`stack merge --apply` or
  `--auto`) is the repo owner's call, not yours, unless they asked.
- Never pass `--admin` without the user's explicit OK. It bypasses branch
  protection and exists only to unwedge a stuck stack.
- Never recommend GitHub's `gh stack` for this workflow unless the user asks
  about `gh stack` itself.
