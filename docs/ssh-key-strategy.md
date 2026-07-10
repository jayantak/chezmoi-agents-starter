# SSH key strategy: on-disk keys vs. 1Password SSH agent

*A worked example of a decision record — the kind of doc worth keeping next to
your dotfiles. The specifics are one setup's; the reasoning is the reusable
part.*

**Decision:** Keep automation-path SSH keys (GitHub auth + commit signing)
**on disk**. Do **not** route them through the 1Password SSH agent. Reserve the
1Password agent for interactive-only hosts.

## Why not the full 1Password SSH agent

The 1Password SSH agent is **presence-based by design**: when the vault locks it
cannot approve a key request, and there is no setting that makes it approve
unattended (that would defeat its security model). The relevant settings only
control *prompt frequency* for a present human, not unattended operation:

- **Remember key approval** — longest option is `until 1Password quits` (already
  the most permissive; the `for N hours` options re-prompt *sooner*).
- **Ask approval for each new** — `application` is the looser of the two choices
  (`application and key` prompts more).

These are already set optimally. They do not help the real problem.

## The real problem

AFK/autonomous agents (Claude, Codex) run `git` operations while no human is
present. Any interactive approval — or a vault that auto-locks mid-session —
**blocks the agent indefinitely**. You return to a stuck agent that could not
push or sign. The 1Password agent is the wrong tool for the unattended
automation path.

## The architecture

A `localGithubKey` chezmoi flag is the escape hatch that implements the split.
When set:

- the SSH config routes `github.com` to an on-disk key with `IdentityAgent none`
  + `IdentitiesOnly yes` — bypassing 1Password entirely.
- the git config omits the `op-ssh-sign` program, so commits sign with the
  on-disk key directly — no Touch ID, never stuck.
- `Host *` still points at the 1Password agent socket for misc interactive
  hosts.

On-disk private keys can remain age-encrypted in the repo; 1Password stays the
backup / source of truth.

## Optional future tightening (safe)

The only safe part of a full migration for this workflow: move **purely
interactive** keys (ones whose connections always have a human at the keyboard)
into the 1Password agent. Touch ID there is fine, and it shrinks the on-disk key
footprint. The GitHub auth + signing keys must stay on disk.

## Settings reference (1Password → Developer)

Safe to leave off for this setup:

- **Generate SSH config file with bookmarked hosts** — only matters if you use
  1Password SSH Bookmarks and `Include` its config; inert if your SSH config is
  hand-managed. Leave **off**.
- **Display key names when authorizing connections** — stores a cleartext copy
  of the key item title so prompts are labeled. Cosmetic.
