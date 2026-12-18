# Roadmap

Where this template stands, what changed recently, and what's worth doing
next. Keep it short and current: update it in the same commit as the work.

## Status (2026-12-18)

- `mise run ci` is green locally and in GitHub CI, on **Ubuntu and macOS**.
  It runs four steps: `check-links` (manifest vs. generated symlink
  templates), `lint` (shellcheck), `test` (bats), `apply-dry-run` (the
  stranger simulation).
- The seam wires Claude Code, Codex, Gemini CLI and Copilot CLI to the one
  shared `agents-source/AGENTS.md`. Claude, Codex and Copilot get the skills
  by symlink; Cursor and Gemini scan `~/.agents/skills` themselves.
- `.chezmoiignore` lists Claude, Codex, Copilot and Gemini runtime state
  (sessions, logs, auth files) so `chezmoi add` can't sweep it into git.

## Done recently

- **CI could not start.** `Homebrew/actions/setup-homebrew@master` stopped
  resolving when that repo renamed its branch to `main`; pinned to `@main`.
- **`mise run check-links` checked the wrong tree.** `.mise.toml` now sets
  `RIG_SYNC_ROOT` to this checkout's `home/`.
- **False "templates are stale" warning on every fresh apply.** The
  `run_onchange_` hook now checks `{{ .chezmoi.sourceDir }}` and tells drift
  (dotrig exit 3) from a dotrig failure.
- **Gemini and Copilot were documented but not wired.** Added
  `~/.gemini/GEMINI.md` and `~/.copilot/copilot-instructions.md` (the path
  Copilot CLI actually reads), both → `../AGENTS.md`.
- **bootstrap.sh** failed on Linux three ways: the `sh -c` one-liner ran it
  under dash (no pipefail), chezmoi landed in `~/.local/bin` off PATH, and
  with no brew or cargo there was no way to get dotrig. Now: `bash -c`, a
  bash guard, PATH fix + hint, and a sha256-checked prebuilt dotrig fallback.
  Covered by `tests/bootstrap.bats` with every installer stubbed.
- **Stranger simulation** now checks every agent path, every skill, every
  manifest entry, that each one links back into the repo, that
  `agents-hello` runs, and that a second apply is a no-op.
- **Tests no longer punish forks:** the provenance marker is required only on
  the four shipped example skills. New checks: SKILL.md front matter, and
  that dry-run answers each prompt in `.chezmoi.toml.tmpl` by its exact text.
- **README** lists what each example skill needs (herdr optional, Linear
  MCP, the `stack` CLI).
- **`agents-hello`** now reports every agent path (ok / missing / dangling)
  and exits 1 if any is broken; `tests/agents-hello.bats` covers it.
- **Docs:** the init answers (name, email, GitHub) now have a worked
  `dot_gitconfig.tmpl` example, and a bats test fails on any broken relative
  link or `#anchor` in the repo's markdown.
- **`tests/lint.sh`** shellchecks scripts, `bin/` helpers, and rendered
  `run_*` templates.

## Next steps

Roughly in order of value:

1. **Cursor config.** Cursor already sees the skills: its loader scans
   `~/.agents/skills` (and `~/.claude/skills`), per Cursor forum threads; the
   official skills docs page redirected elsewhere when checked. Not yet
   wired: a user-level `cli-config.json` / `hooks.json` example like the
   upstream dotfiles repo's `dot_cursor/`.
2. **Gemini settings.** `GEMINI.md` is wired and Gemini CLI scans
   `~/.agents/skills` itself. A `~/.gemini/settings.json` example is not
   shipped; it is user config Gemini also writes to, so it would need the
   symlink treatment.
3. **Release hygiene for dotrig in CI.** CI installs whatever the tap's latest
   dotrig is. If a dotrig release changes `sync-links` output, this repo's
   CI breaks with no change here. Consider pinning a version.

## Working on this repo

See [`AGENTS.md`](AGENTS.md). Tools needed locally: chezmoi, dotrig, bats,
shellcheck, python3, mise.
