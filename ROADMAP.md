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
- **Cursor and Gemini configs:** `~/.cursor/cli-config.json`,
  `~/.cursor/hooks.json` (a guarded dotrig shell-command hook) and
  `~/.gemini/settings.json` (reads `AGENTS.md` as well as `GEMINI.md`), all
  symlinked into `agents-source/`.
- **dotrig is not pinned in CI**, by choice: CI should test what a new fork
  installs. A weekly scheduled run (Mondays) catches upstream breakage.
- **`tests/lint.sh`** shellchecks scripts, `bin/` helpers, and rendered
  `run_*` templates.
- **Example skills refreshed from upstream** (generic parts only):
  `stack` now defers to `stack skill`, the guide shipped with the CLI, so it
  can't drift from the installed version; `linear-ticket` works with
  whichever Linear tools the harness exposes; `handoff` points worker
  spawning at `dispatch`.

## Next steps

1. **Cursor rules / Gemini skills.** Cursor and Gemini now get config files
   and see `~/.agents/skills`. Cursor's user rules and Gemini's
   `~/.gemini/commands/` aren't wired; add them only if a portable,
   file-based form exists.
2. **Watch the weekly CI run.** CI tracks the latest chezmoi and dotrig on
   purpose (that's what a new fork gets). If a release breaks it, fix the
   template or, if dotrig regressed, fix dotrig; pin a version only as a
   stopgap.
3. **Keep the example skills in step with upstream, by hand.** Upstream's
   `dispatch` and `handoff` now depend on private tooling (a fleet CLI and
   a T3 harness), so a wholesale copy would break them here. Port only the
   generic changes, as on 2026-12-18; `dispatch` still has none to take.

## Working on this repo

See [`AGENTS.md`](AGENTS.md). Tools needed locally: chezmoi, dotrig, bats,
shellcheck, python3, mise.
