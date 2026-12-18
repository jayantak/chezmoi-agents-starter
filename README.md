# chezmoi-agents-starter

A clone-and-go [chezmoi](https://chezmoi.io) skeleton for managing your AI
coding agents — Claude Code, Codex, Cursor, Gemini, Copilot — from **one source
of truth**, wired into `$HOME` with symlinks so edits are live and committing is
one command.

One tree, `agents-source/`, holds your shared `AGENTS.md`, per-agent configs,
skills, and helper binaries. A generated symlink seam points every agent's
real config path at that tree. Edit `~/.claude/skills/dispatch/SKILL.md` (or
let an agent edit it) and you've edited the git-tracked file directly — no
sync step, nothing to remember, nothing to go stale.

Four real, non-toy skills ship as worked examples: **dispatch** (fan out
parallel worker agents), **handoff** (package work for a fresh session),
**linear-ticket** (write agent-ready tickets), and **stack** (manage stacked
PRs). Keep them, edit them, or delete them.

| Skill | Needs |
|---|---|
| dispatch | `git`; uses [herdr](https://herdr.dev) for visible panes if installed, else a portable worktree + background-process backend |
| handoff | `git` |
| linear-ticket | Linear tools in your agent (a Linear MCP server or plugin) |
| stack | the `stack` CLI (`npm install -g @kitlangton/stack`; `stack skill` prints its guide) and `gh` or `glab`, authenticated |

## Why this exists

Every agent wants its own config directory — `~/.claude/`, `~/.codex/`,
`~/.cursor/` — each with its own instructions file, skill format, and hook
config. Run more than one agent and you're maintaining parallel copies of the
same house rules. Worse, agents **write to their own configs** (Claude Code
rewrites `settings.json` on a permission grant; Cursor appends on an allowed
command), so a copy-based dotfile tool goes stale the moment an agent edits its
target file.

This template solves that with symlinks instead of copies for anything
agent-related, plus one shared `AGENTS.md` every agent resolves to. The full
reasoning — and the case for chezmoi's *templates* for machine-specific files
alongside *symlinks* for agent config — is in
[`docs/pattern.md`](docs/pattern.md).

## Quick start

```bash
# 1. bootstrap on a fresh machine (installs chezmoi and the dotrig helper
#    CLI — via Homebrew on macOS — then applies this repo). Use bash, not sh:
bash -c "$(curl -fsSL https://raw.githubusercontent.com/jayantak/chezmoi-agents-starter/main/bootstrap.sh)"

# — or, if you already have chezmoi and dotrig:
chezmoi init --apply jayantak/chezmoi-agents-starter
```

Or click the green **"Use this template"** button on GitHub to get your own
copy first, then point `chezmoi init --apply` (or `bootstrap.sh`'s `REPO=`
override) at your fork instead of `jayantak/chezmoi-agents-starter`.

You'll be prompted for your name, email, GitHub username, and whether to set
up age-encrypted secrets (skip that unless you already know you want it — see
`home/.chezmoi.toml.tmpl`). Nothing in the starter reads those answers yet;
they're for your own templates, such as a `.gitconfig` (see
[`docs/customizing.md`](docs/customizing.md#add-a-machine-specific-file-a-template)).
The first `apply` creates the symlink seam:
`~/.agents`, `~/AGENTS.md`, `~/CLAUDE.md`, and each agent's skills directory
all resolve into this repo's `home/agents-source/`. Run `agents-hello` — a
worked-example helper binary — to check that every agent's config path
resolves and see which skills loaded (it exits 1 if any path is missing).

## What's inside

```
.
├── bootstrap.sh              # fresh-machine installer: Homebrew, chezmoi, dotrig, then apply
├── .mise.toml                 # task runner: sync-links, check-links, lint, test, apply-dry-run, ci
├── .github/workflows/ci.yml   # runs the same checks on every push/PR
├── docs/
│   ├── pattern.md              # the conceptual walkthrough — read this first
│   └── ssh-key-strategy.md     # worked example of a decision record
├── tests/
│   ├── repo-structure.bats     # structural invariants (manifest, symlinks, hygiene)
│   ├── bootstrap.bats          # bootstrap.sh behavior, with every installer stubbed
│   ├── agents-hello.bats       # the example helper's missing/dangling reports
│   ├── lint.sh                 # shellcheck, including rendered run_* scripts
│   └── dry-run.sh              # "stranger simulation": apply into a throwaway $HOME
└── home/                       # the chezmoi source dir (see .chezmoiroot)
    ├── .chezmoi.toml.tmpl        # prompts: name, email, github, age
    ├── .chezmoiignore             # excludes agents-source/ from being copied
    ├── agents-source/              # THE payload — never copied, served live via symlinks
    │   ├── AGENTS.md                 # shared cross-agent instructions
    │   ├── manifest.json              # index of skills + PATH helpers (drives sync-links)
    │   ├── claude/CLAUDE.md            # Claude Code overlay
    │   ├── codex/config.toml            # Codex config
    │   ├── cursor/{cli-config,hooks}.json # Cursor CLI config + a shell-command hook
    │   ├── gemini/settings.json          # Gemini CLI: also read AGENTS.md context files
    │   ├── skills/<name>/SKILL.md        # shared skill definitions (4 shipped)
    │   └── bin/<helper>                   # helper binaries (+x, tracked in git)
    ├── symlink_AGENTS.md.tmpl      # ~/AGENTS.md          -> agents-source/AGENTS.md
    ├── symlink_CLAUDE.md            # ~/CLAUDE.md          -> AGENTS.md
    ├── symlink_dot_agents.tmpl     # ~/.agents             -> agents-source/
    ├── private_dot_claude/          # ~/.claude/ symlink templates
    ├── dot_codex/                   # ~/.codex/ symlink templates (config + per-skill)
    ├── dot_cursor/                  # ~/.cursor/ symlink templates (cli-config, hooks)
    ├── dot_gemini/                  # ~/.gemini/: GEMINI.md -> ../AGENTS.md, settings.json
    ├── private_dot_copilot/         # ~/.copilot/: copilot-instructions.md -> ../AGENTS.md, skills -> ../.agents/skills
    └── dot_local/bin/                # ~/.local/bin symlink templates (helper binaries)
```

`.chezmoiroot` points chezmoi's source root at `home/`, which is why repo
metadata (this README, `docs/`, `tests/`, CI, `.mise.toml`, `bootstrap.sh`)
sits *above* `home/` — chezmoi never touches it, so it needs no ignore entry
and no template syntax.

## Customizing it

- **Add a skill:** `mkdir -p ~/.agents/skills/my-skill && $EDITOR
  ~/.agents/skills/my-skill/SKILL.md`. To let Codex see it too (it needs a
  per-skill symlink to avoid colliding with its built-ins), add `my-skill` to
  `codex_skills` in `manifest.json`, then `dotrig dots sync-links && chezmoi
  apply`.
- **Add a helper binary:** drop it in `agents-source/bin/`, add a
  `path_entries` entry to `manifest.json`, then `dotrig dots sync-links &&
  chezmoi apply` — it lands on `~/.local/bin`.
- **Edit shared instructions:** edit `~/AGENTS.md` (or `agents-source/AGENTS.md`
  directly) — every agent sees the change immediately, no apply needed.
- **Keep or delete the four example skills** in `agents-source/skills/` — they're
  real, but they're yours to replace with your own once you've seen the pattern
  work.

`dotrig dots sync-links` is the one command that keeps this all honest: it
regenerates the per-skill and per-binary symlink templates from
`manifest.json` and prunes stale ones. `--check` reports drift without
writing, which is what CI runs. Step-by-step instructions for each of the
above — plus removing an example skill and adopting the pattern incrementally
into an existing dotfiles repo — are in
[`docs/customizing.md`](docs/customizing.md); the *why* behind the mechanics
lives in [`docs/pattern.md`](docs/pattern.md).

## Validating your setup

```bash
mise run ci             # everything CI runs: check-links, lint, test, apply-dry-run
mise run check-links     # symlink templates in sync with manifest.json?
mise run lint             # shellcheck every script, incl. rendered run_* templates
mise run test              # bats tests/ — structural invariants
mise run apply-dry-run       # apply this repo into a throwaway $HOME and verify the seam
```

Requires [chezmoi](https://chezmoi.io) and
[`dotrig`](https://github.com/jayantak/dotrig)
(`brew install jayantak/tap/dotrig`) — `bootstrap.sh` installs both.

## Where to go next

- [`docs/pattern.md`](docs/pattern.md) — the full conceptual walkthrough: why
  symlinks over `chezmoi re-add`, how the manifest drives generated links, how
  each agent's config path resolves back to one `AGENTS.md`.
- [`docs/customizing.md`](docs/customizing.md) — step-by-step: add a skill, add
  a helper binary, edit shared instructions, remove an example skill, adopt
  the pattern incrementally.
- [`docs/ssh-key-strategy.md`](docs/ssh-key-strategy.md) — a worked example of
  a decision record worth keeping next to your dotfiles (on-disk automation
  keys vs. the 1Password SSH agent).
- [`AGENTS.md`](AGENTS.md) — how an agent (or you) should work *on this repo
  itself*: validation commands, the symlink-canonical convention this repo
  demonstrates, and where to look before making a change.

## Requirements

- [chezmoi](https://chezmoi.io) and [`dotrig`](https://github.com/jayantak/dotrig)
  (`brew install jayantak/tap/dotrig`) — the `bootstrap.sh` installs both.
- macOS or Linux.

## License

MIT — see [LICENSE](LICENSE).
