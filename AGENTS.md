# AGENTS.md — working on this repo

You are in **`chezmoi-agents-starter`**, a public chezmoi template. Its docs
and structure *are* the product — people fork this repo (or run
`chezmoi init --apply`) to get a working multi-agent dotfiles seam. Treat
README.md, `docs/`, and this file as user-facing surface, not incidental
notes.

`CLAUDE.md` in this directory is a symlink to this file. Codex, Cursor,
Copilot, and Gemini read `AGENTS.md` directly.

## Two trees, two rules

`.chezmoiroot` points chezmoi's source root at `home/`. That split matters:

| Lives at | Is | Rule |
|---|---|---|
| repo root (this file, `README.md`, `docs/`, `tests/`, `.github/`, `.mise.toml`, `bootstrap.sh`) | project metadata | chezmoi never touches it — edit directly |
| `home/**` | the chezmoi *source* | templates get rendered/copied to `$HOME` on `apply`; `symlink_*` files become symlinks instead |
| `home/agents-source/**` | the payload the template demonstrates | `.chezmoiignore`d — chezmoi never copies it; `symlink_*` templates elsewhere point *into* it |

`home/agents-source/AGENTS.md` and `home/agents-source/claude/CLAUDE.md` are
**shipped example content** — the cross-agent instructions a fork's `$HOME`
ends up with. They are payload, not operating instructions for this repo.
Don't confuse them with this file.

## Validate before committing

```bash
mise run ci             # everything CI runs, in order: check-links, lint, test, apply-dry-run
```

Individually:

```bash
mise run check-links     # dotrig dots sync-links --check — symlink_*.tmpl in sync with manifest.json?
mise run lint              # tests/lint.sh — shellcheck scripts, bin/ helpers, and rendered run_* templates
mise run test               # bats tests/ — structural invariants (manifest refs resolve, hygiene, valid TOML/JSON)
mise run apply-dry-run       # tests/dry-run.sh — chezmoi init --apply into a throwaway $HOME, verify the seam resolves
```

Requires [chezmoi](https://chezmoi.io) and
[`dotrig`](https://github.com/jayantak/dotrig) (`brew install
jayantak/tap/dotrig`) on `$PATH`, plus `bats`, `shellcheck` and `python3` for
the tests. CI (`.github/workflows/ci.yml`) installs them fresh on every push/PR — if a change only works with a locally-cached
tool state, it will fail there.

## Gotchas

- **Never `chezmoi add` anything under `agents-source/`.** It's served live
  through symlinks specifically so there's no copy to drift; `chezmoi add`
  would replace a symlink with a tracked copy and defeat the whole pattern.
- **`manifest.json` is generated-link source of truth, not hand-edited
  targets.** Add a Codex skill or a helper binary by editing
  `home/agents-source/manifest.json`, then run `dotrig dots sync-links` to
  regenerate `home/dot_codex/skills/symlink_*.tmpl` and
  `home/dot_local/bin/symlink_*.tmpl`. Hand-editing the generated `symlink_*`
  files directly will just get overwritten (or flagged as drift by
  `check-links`).
- **Symlink content is a relative or absolute *path string*, not the target
  file.** e.g. `home/symlink_CLAUDE.md` contains the literal text `AGENTS.md`;
  `home/private_dot_claude/symlink_CLAUDE.md.tmpl` contains
  `{{ .chezmoi.sourceDir }}/agents-source/claude/CLAUDE.md`. Read the
  `symlink_*` file's *contents* to find what it resolves to, not its name.
- **`bats` tests assert structure, not behavior** — they check that manifest
  entries point at real files, symlink templates resolve, TOML/JSON parse, and
  no secrets/private keys leaked into the repo. `tests/dry-run.sh` is the one
  that actually renders the template into a throwaway `$HOME` and confirms an
  agent's skills directory would really load the four shipped skills.
- **The four shipped skills carry a provenance marker** (`<!-- synced from
  ... -->` — see `tests/repo-structure.bats`) from the upstream dotfiles repo
  they're worked-example copies of. If you edit them here, that's fine — this
  is a template, forks own their copy — but don't strip the marker without
  reason; a test checks for it.
- Never list an AI as a git commit author (applies to this repo like every
  other convention here).

## Where deeper truth lives

- [`ROADMAP.md`](ROADMAP.md) — current status, recent fixes, and next steps.
  Update it in the same commit as the work it describes.
- [`README.md`](README.md) — getting-started, quickstart, what's inside,
  customizing.
- [`docs/pattern.md`](docs/pattern.md) — the conceptual walkthrough: why
  symlinks over `chezmoi re-add`, how the manifest drives generated links, the
  full agent-config-path table.
- [`docs/ssh-key-strategy.md`](docs/ssh-key-strategy.md) — worked example of a
  decision record.
- [`home/agents-source/AGENTS.md`](home/agents-source/AGENTS.md) — the
  *payload* AGENTS.md a fork's `$HOME` receives; edit it to change what this
  template ships to adopters, not to change how you work on this repo.
