# AGENTS.md

Cross-agent instructions for this `$HOME`. This one file is the single source of
truth: `~/AGENTS.md`, `~/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`
and `~/.copilot/copilot-instructions.md` all resolve here through symlinks,
and each agent can also get a thin overlay (`~/.claude/CLAUDE.md`, etc.) for
tool-specific notes. Keep this file lean — put detailed workflows in
skills or docs, and leave only stable, cross-agent rules here.

## The layout

Everything an agent needs lives under `agents-source/` in this repo:

```
agents-source/
  AGENTS.md            # this file — cross-agent global rules
  manifest.json        # index of skills + PATH helpers (drives sync-links)
  claude/CLAUDE.md     # Claude Code overlay
  codex/config.toml    # Codex config
  cursor/              # Cursor CLI config + hooks
  gemini/settings.json # Gemini CLI settings
  skills/<name>/SKILL.md   # shared agent skills
  bin/<helper>         # helper binaries symlinked onto PATH
```

`agents-source/` is `.chezmoiignore`d, so chezmoi never copies it into `$HOME`.
Instead, `symlink_*` templates point each agent's real config path *into* this
tree. Editing `~/.claude/skills/dispatch/SKILL.md` edits the repo file directly —
then commit it. One place to change; every agent sees it.

## Adding a skill

1. Create `agents-source/skills/<name>/SKILL.md` (front-matter `name` +
   `description`, then the instructions).
2. If Codex should see it too, add `<name>` to `codex_skills` in
   `manifest.json`.
3. Run `dotrig dots sync-links` to (re)generate the symlink templates, then
   `chezmoi apply`.

## Adding a helper binary

1. Drop the script in `agents-source/bin/<name>` and make it executable.
2. Add an entry to `path_entries` in `manifest.json`.
3. `dotrig dots sync-links && chezmoi apply` — it lands on `~/.local/bin`.

## Conventions

- Never list an AI as a git commit author.
- Keep secrets out of this tree. It is served live through symlinks, so nothing
  here is encrypted at rest — put real secrets behind your own age/1Password
  flow, not in `agents-source/`.
- Prefer clear code and docs over comments; document the *why*, not the *what*.
