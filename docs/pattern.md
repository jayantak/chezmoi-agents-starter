# Managing AI agent configs without losing your mind

*A pattern for keeping Claude Code, Codex, Cursor, Gemini, and Copilot in sync
using [chezmoi](https://chezmoi.io) — and the starter repo that implements it.*

You're reading the long-form walkthrough of what
[`chezmoi-agents-starter`](https://github.com/jayantak/chezmoi-agents-starter)
sets up. Clone it (or hit **“Use this template”**) and you get this whole
pattern working in one `chezmoi apply`.

---

## Why this matters

Every AI coding agent wants its own config directory. Claude Code reads
`~/.claude/`. Cursor reads `~/.cursor/`. Codex reads `~/.codex/`. Each wants
global instructions, skill definitions, and hook scripts at tool-specific paths.

If you use more than one agent — and most of us do — you're maintaining parallel
configs. Shared conventions (command guards, MCP URLs, house style) live in
multiple files. Change one, forget the others, and your agents give inconsistent
answers.

Worse: **agents edit their own configs.** Claude Code writes to `settings.json`
when you approve a permission. Cursor appends to its config when you allow a
shell command. If a dotfile tool copies source → target, the source is now
stale the moment the agent writes.

This is a solved problem. Here's the pattern.

---

## The idea in 30 seconds

Use chezmoi with two file-management strategies:

1. **Templates** (chezmoi *copies*) for files that vary by machine — `.zshrc`,
   `.gitconfig`. These use Go-template conditionals like
   `{{ if eq .ostype "macos" }}`.
2. **Symlinks** for agent configs — instructions, skills, hooks. These point
   from `$HOME` *into* the chezmoi source repo. When an agent edits the file,
   the write follows the symlink and lands directly in git-tracked source. No
   sync step, nothing to remember.

One `agents-source/` directory holds everything — per-tool configs, shared
instructions, shared skills, helper scripts — and symlinks wire it into the
paths each tool expects.

---

## Architecture

```
your dotfiles repo
├── .chezmoiroot                      # → "home" (splits repo meta from source)
├── bootstrap.sh                      # installs chezmoi + dotrig, then applies
└── home/                             # the chezmoi source dir
    ├── .chezmoi.toml.tmpl            # prompts: name, email, github, …
    ├── .chezmoiignore               # excludes agents-source/ from apply
    ├── agents-source/               # NOT applied — served live via symlinks
    │   ├── AGENTS.md                #   shared global instructions
    │   ├── manifest.json            #   drives generated symlinks
    │   ├── claude/CLAUDE.md         #   Claude-specific overlay
    │   ├── codex/config.toml        #   Codex config
    │   ├── cursor/, gemini/         #   Cursor and Gemini CLI config
    │   ├── skills/<name>/SKILL.md   #   shared skill definitions
    │   └── bin/<helper>             #   helper scripts (+x in git)
    ├── symlink_dot_agents.tmpl      # ~/.agents          → agents-source/
    ├── symlink_AGENTS.md.tmpl       # ~/AGENTS.md        → agents-source/AGENTS.md
    ├── private_dot_claude/          # ~/.claude/ symlink templates
    ├── dot_codex/                   # ~/.codex/ symlink templates
    ├── dot_cursor/                  # ~/.cursor/ cli-config + hooks templates
    ├── dot_gemini/                  # ~/.gemini/ GEMINI.md + settings.json
    ├── private_dot_copilot/         # ~/.copilot/ instructions + skills links
    └── dot_local/bin/               # ~/.local/bin symlink templates (helpers)
```

### What makes it work

`agents-source/` is in `.chezmoiignore`, so chezmoi never copies it during
`apply` — it's a normal git-tracked directory. The `symlink_*` template files
each contain a single line, the path to their target — absolute, via
`.chezmoi.sourceDir`, for links into `agents-source/`:

```
{{ .chezmoi.sourceDir }}/agents-source/claude/CLAUDE.md
```

`chezmoi apply` turns that into `~/.claude/CLAUDE.md` → a symlink at that path.
From then on, any edit to `~/.claude/CLAUDE.md` — by you or by Claude Code —
writes straight into the git-tracked file. The repo *is* reality.

Links from one home path to another (`~/CLAUDE.md` → `AGENTS.md`,
`~/.gemini/GEMINI.md` → `../AGENTS.md`) need no template: they're plain
`symlink_*` files holding a relative path, resolved from the link's own
directory.

---

## How things connect

### Shared instructions — one file, every agent

All the agents read the same `AGENTS.md` through tool-appropriate paths:

| Agent | Reads from | Points at |
|---|---|---|
| Claude Code (global) | `~/CLAUDE.md` | `~/AGENTS.md` → `agents-source/AGENTS.md` |
| Claude Code (overlay) | `~/.claude/CLAUDE.md` | `agents-source/claude/CLAUDE.md` |
| Codex | `~/.codex/AGENTS.md` | `../AGENTS.md` → `agents-source/AGENTS.md` |
| Gemini | `~/.gemini/GEMINI.md` | `../AGENTS.md` → `agents-source/AGENTS.md` |
| Copilot CLI | `~/.copilot/copilot-instructions.md` | `../AGENTS.md` → `agents-source/AGENTS.md` |

Gemini CLI only reads `GEMINI.md` by default. The shipped
`agents-source/gemini/settings.json` (linked to `~/.gemini/settings.json`)
sets `context.fileName` to `["AGENTS.md", "GEMINI.md"]`, so it also picks up
each project's `AGENTS.md`, like the other agents do.

Change it once; every agent sees the update immediately — no apply needed,
it's a symlink.

### Shared skills

Skills are front-matter markdown at `agents-source/skills/<name>/SKILL.md`.
Claude Code and Copilot CLI discover them through a directory-symlink chain,
and Cursor and Gemini CLI scan `~/.agents/skills` directly:

```
~/.agents          → agents-source           (chezmoi symlink)
~/.claude/skills   → ../.agents/skills        (relative symlink)
~/.copilot/skills  → ../.agents/skills        (relative symlink)
```

Codex wants a per-skill symlink (it has built-in skills that would otherwise
collide), so those are generated from the manifest:

```json
{ "codex_skills": ["dispatch", "handoff", "linear-ticket", "stack"] }
```

`dotrig dots sync-links` reads the manifest and creates/removes the per-skill
symlink templates under `dot_codex/skills/`. Run it with `--check` to report
drift without writing — that's what CI does.

### The four skills you get

The starter ships four real, non-toy skills as worked examples — keep, edit, or
delete them:

- **dispatch** — fan out parallel worker agents, each in its own git worktree,
  and keep the coordinator's context small. Degrades gracefully from a terminal
  multiplexer to plain background processes.
- **handoff** — package the current session into a paste-once kickoff prompt for
  a fresh agent.
- **linear-ticket** — write Linear tickets an agent can pick up cold.
- **stack** — manage stacked PRs/MRs in squash-merge repos.

They also demonstrate *graceful degradation*: dispatch works without a specific
multiplexer, linear-ticket works without a memory CLI.

### Shared hook binaries

Helper scripts live in `agents-source/bin/` and are symlinked onto
`~/.local/bin` via the manifest's `path_entries`. Each agent's hook config
references them by name on `$PATH`, guarded so a missing binary is a no-op:

```json
{ "command": "command -v my-hook >/dev/null && my-hook" }
```

The `command -v … &&` guard keeps a fresh-machine bootstrap from failing before
the binary is installed.

The starter's Cursor hook (`agents-source/cursor/hooks.json`, linked to
`~/.cursor/hooks.json`) is a worked example. Before each shell command it
runs `dotrig agent hook dcg-pre-shell`, which passes the command to a
`dcg` policy engine if you have one and allows it otherwise, so it is safe
to ship before you've installed anything:

```json
{ "command": "command -v dotrig >/dev/null && dotrig agent hook dcg-pre-shell" }
```

### The manifest

`agents-source/manifest.json` is the single source of truth for two kinds of
generated links — `codex_skills` (per-skill Codex symlinks) and `path_entries`
(helper-binary symlinks). `dotrig dots sync-links` regenerates them and prunes
stale ones; `--check` reports drift. One index, checked by CI, no hand-editing.

### Tracked vs. ignored

`.chezmoiignore` separates versioned config from runtime state: instructions,
skills, and configs travel with you (as symlinks); sessions, history, caches,
and auth tokens stay local.

---

## Day-to-day

**An agent edits a config** → nothing to do; the write already landed in the
repo via the symlink. Commit at a stopping point.

**New machine:**

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/jayantak/chezmoi-agents-starter/main/bootstrap.sh)"
```

Installs chezmoi and the `dotrig` helper, prompts for your identity, and applies
everything — every agent configured identically from the first session.

Step-by-step instructions for adding a skill, adding a helper binary, and the
other everyday changes are in [`customizing.md`](customizing.md) — this doc
stays focused on why the pattern is shaped the way it is.

---

## Key design decisions

**Why symlinks instead of `chezmoi re-add`?** `re-add` is a manual step you have
to remember; forget it and the repo lies. Symlinks remove the step — the repo
*is* the live file.

**Why `agents-source/` in `.chezmoiignore`?** Otherwise chezmoi would try to
apply it as `~/agents-source/`. The ignore leaves it as source-space content;
the `symlink_*` templates reference into it.

**Why `$PATH`-based hook binaries, not absolute paths?** Portability — the same
config works on any machine with `~/.local/bin` on `$PATH`, no path fixups after
init. The `command -v` guard handles bootstrap ordering.

**Why scripts in `agents-source/bin/`, not `dot_local/bin/`?** chezmoi's
`executable_` prefix only sets `+x` on *copied* files; symlinks skip that
codepath. So scripts live in `agents-source/bin/` with `+x` tracked in git and
`~/.local/bin` symlinks point at them.

---

## Trying it

Fork the starter (or **“Use this template”**), then:

```bash
chezmoi init --apply <your-fork>
```

Or adopt it incrementally in your existing dotfiles — see
[`customizing.md`](customizing.md#adopt-the-pattern-incrementally-into-an-existing-dotfiles-repo)
for the step order: start with a shared `AGENTS.md`, move one agent's config
to symlinks, add the manifest when you have 3+ helpers or need per-skill
Codex links, add the drift check to CI once a broken symlink has bitten you.

The generated-symlink tooling is [`dotrig`](https://github.com/jayantak/dotrig)
(`brew install jayantak/tap/dotrig`); the skeleton is
[`chezmoi-agents-starter`](https://github.com/jayantak/chezmoi-agents-starter).
