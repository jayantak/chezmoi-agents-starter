# chezmoi-agents-starter

A clone-and-go [chezmoi](https://chezmoi.io) skeleton for managing your AI
coding agents — Claude Code, Codex, Cursor, Gemini, Copilot — from **one source
of truth**, wired into `$HOME` with symlinks so edits are live and committing is
one command.

One tree, `agents-source/`, holds your shared `AGENTS.md`, per-agent configs,
skills, and helper binaries. A generated symlink seam points every agent's
real config path at that tree. Add a skill once; every agent sees it.

Four real, non-toy skills ship as worked examples: **dispatch** (fan out
parallel worker agents), **handoff** (package work for a fresh session),
**linear-ticket** (write agent-ready tickets), and **stack** (manage stacked
PRs). Keep them, edit them, or delete them.

> Use the green **“Use this template”** button, or:
> `chezmoi init --apply jayantak/chezmoi-agents-starter`

## Quick start

```bash
# 1. bootstrap on a fresh machine (installs Homebrew, chezmoi, and the
#    dotrig helper CLI from the tap, then applies this repo):
sh -c "$(curl -fsSL https://raw.githubusercontent.com/jayantak/chezmoi-agents-starter/main/bootstrap.sh)"

# — or, if you already have chezmoi:
chezmoi init --apply jayantak/chezmoi-agents-starter
```

You’ll be prompted for your name, email, and GitHub username. First apply
creates the symlink seam; `~/.agents`, `~/AGENTS.md`, and each agent’s skills
directory resolve into this repo’s `agents-source/`.

## How it composes

See [`docs/`](docs/) for the full walkthrough. The short version:

- **`.chezmoiroot` → `home/`** splits repo metadata (this README, `tests/`, CI)
  from the chezmoi source.
- **`home/agents-source/`** is the single payload tree, `.chezmoiignore`d so
  chezmoi never copies it — it’s served *live* through symlinks instead.
- **`home/agents-source/manifest.json`** lists your skills and helper binaries;
  `dotrig dots sync-links` generates the per-skill and per-binary symlink
  templates from it (CI checks they’re in sync).
- **Edit in place, commit once.** Because the agent configs are symlinks into
  this repo, editing `~/.claude/skills/dispatch/SKILL.md` edits the repo file
  directly.

## Requirements

- [chezmoi](https://chezmoi.io) and [`dotrig`](https://github.com/jayantak/dotrig)
  (`brew install jayantak/tap/dotrig`) — the `bootstrap.sh` installs both.
- macOS or Linux.

## License

MIT — see [LICENSE](LICENSE).
