# How to customize your fork

This assumes you've already run `bootstrap.sh` or `chezmoi init --apply` once
and have a working seam (`~/.agents`, `~/AGENTS.md`, agent skill directories
all resolving). If you haven't, start with the [README quick
start](../README.md#quick-start); if you want the concepts behind *why* any
of this works, read [`pattern.md`](pattern.md) first.

## Add a skill

```bash
mkdir -p ~/.agents/skills/my-skill
$EDITOR ~/.agents/skills/my-skill/SKILL.md
```

`SKILL.md` needs front matter with `name` (matching the directory name) and
`description`, then the instructions body; `mise run test` checks both.
Claude Code picks it up immediately — no apply needed, because
`~/.claude/skills` resolves through the `~/.agents/skills` symlink chain
straight into your edit. Cursor and Gemini CLI scan `~/.agents/skills`
themselves, so they see the skill the same way, as does any other agent that reads `~/.agents/skills`
or `~/.claude/skills`.

Codex is different: it needs a **per-skill** symlink (it ships its own
built-in skills that would otherwise collide with a wholesale directory
link). To let Codex see the new skill:

1. Add `"my-skill"` to `codex_skills` in `agents-source/manifest.json`.
2. Regenerate the generated symlink templates and apply:

   ```bash
   dotrig dots sync-links && chezmoi apply
   ```

`dotrig dots sync-links` reads the manifest and writes
`home/dot_codex/skills/symlink_my-skill.tmpl`; `chezmoi apply` turns that into
the real `~/.codex/skills/my-skill` symlink.

## Add a helper binary

Helper binaries are shell scripts your agents' hooks can call by name on
`$PATH` — `agents-hello` is the shipped example.

1. Drop the script in `agents-source/bin/<name>` and `chmod +x` it. (Scripts
   live here, not in `home/dot_local/bin/` directly, because chezmoi's
   `executable_` prefix only sets `+x` on files it *copies* — symlinked files
   skip that codepath, so the source file itself needs to carry the bit in
   git.)
2. Add an entry to `path_entries` in `agents-source/manifest.json`:

   ```json
   { "name": "my-tool", "source": "agents-source/bin/my-tool" }
   ```

3. `dotrig dots sync-links && chezmoi apply` — it lands on `~/.local/bin/my-tool`.

Reference it from a hook config with a `command -v` guard so a fresh machine
that hasn't applied yet doesn't hard-fail:

```json
{ "command": "command -v my-tool >/dev/null && my-tool" }
```

## Edit shared instructions

`~/AGENTS.md` (all agents) and `~/.claude/CLAUDE.md` (Claude-only overlay) are
symlinks into `agents-source/`. Edit them directly, or let an agent edit
them — either way the write lands in the git-tracked file in your dotfiles
repo, live, with no sync step. Commit at a stopping point.

To add a Claude-specific rule without touching what Codex/Cursor/Gemini see,
edit `agents-source/claude/CLAUDE.md`, not `agents-source/AGENTS.md`.

## Add a machine-specific file (a template)

Agent config is symlinked; everything else that varies per machine is a
chezmoi *template*, copied on `apply`. The answers you gave at `init` (name,
email, GitHub username) are template data, so a git config takes a few lines.
Create `dot_gitconfig.tmpl` in your source dir (`chezmoi source-path`):

```ini
[user]
    name = {{ .name | quote }}
    email = {{ .email | quote }}
[github]
    user = {{ .github | quote }}
```

Then `chezmoi diff` to see what it would change in an existing `~/.gitconfig`,
and `chezmoi apply`. `chezmoi data` shows every value a template can use, and
`chezmoi edit ~/.gitconfig` edits the template rather than the rendered file.
Keep this kind of file out of `agents-source/`: that tree is symlinked, never
rendered.

## Remove or replace an example skill

The four shipped skills (`dispatch`, `handoff`, `linear-ticket`, `stack`) are
real, working examples, not placeholders — but they're yours to delete once
you've seen the pattern work:

```bash
cd "$(chezmoi source-path)"        # your fork's home/ (see .chezmoiroot)
rm -rf agents-source/skills/dispatch
# if it was in codex_skills, remove that entry too:
$EDITOR agents-source/manifest.json
dotrig dots sync-links && chezmoi apply
```

`tests/repo-structure.bats` checks that every directory under
`agents-source/skills/` has a `SKILL.md` and that every `codex_skills` entry
in the manifest resolves to a real skill directory — keep those two in sync
or `mise run test` will fail.

## Adopt the pattern incrementally into an existing dotfiles repo

You don't have to take the whole skeleton at once:

1. Start with just a shared `AGENTS.md`, symlinked to `~/AGENTS.md` and into
   each tool's config dir.
2. Move one agent's config to symlinks at a time.
3. Add `manifest.json` + `dotrig dots sync-links` once you have three or more
   helper binaries, or need Codex's per-skill symlinks.
4. Add the `check-links` step to your own CI once a broken symlink has bitten
   you once — that's usually the point it stops feeling optional.

## Validate after any change

```bash
mise run ci
```

Runs `check-links` (manifest vs. generated symlink templates), `lint`
(shellcheck, including your `bin/` helpers and rendered `run_*` scripts),
`test` (bats structural invariants and `bootstrap.sh` behavior), and
`apply-dry-run` (renders this repo into a throwaway `$HOME` and confirms every
agent path, skill and manifest entry links back into the repo — the same
"stranger simulation" CI runs on every push). The checks read skill and
helper names from the tree and the manifest, so deleting or adding one needs
no test edits. Run it before committing;
`.github/workflows/ci.yml` runs the identical steps on the PR.
