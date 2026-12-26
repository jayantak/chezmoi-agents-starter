#!/usr/bin/env bash
# Stranger simulation: init + apply this repo into a throwaway HOME with the
# prompts pre-answered, then assert the agent seam resolves — every agent's
# instructions path, every shipped skill, every manifest entry — and that each
# one is a live symlink back into this checkout (the no-drift property).
# This is what CI runs and what a first-time clone must satisfy.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
SRC="$REPO_ROOT/home"
DEST="$(mktemp -d)"
LOG="$DEST.log"
trap 'rm -rf "$DEST" "$LOG"' EXIT

cz() { HOME="$DEST" chezmoi --source "$REPO_ROOT" "$@"; }

echo "==> chezmoi init --apply into $DEST"
# chezmoi's --prompt* flags are keyed by the prompt TEXT (kept in sync with
# .chezmoi.toml.tmpl). useAge=false skips the age-recipient prompt.
cz init --apply < /dev/null \
  --promptString "Full name (git author, identity)=Test User" \
  --promptString "Primary email (git author, identity)=test@example.com" \
  --promptString "GitHub username=testuser" \
  --promptBool "Set up age-encrypted secrets (needs an age key at ~/.config/chezmoi/key.txt)=false" \
  2>&1 | tee "$LOG"

fail=0
ok()  { echo "  ok   $1"; }
bad() { echo "  FAIL $1"; fail=1; }

# check <description> <test args...> — one assertion per line, no A && B || C.
check() {
  local desc="$1"
  shift
  if "$@"; then ok "$desc"; else bad "$desc"; fi
}

# resolve <path>: fully symlink-resolved path. Portable (macOS realpath has no
# -e), so forks can run `mise run ci` locally.
resolve() { python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$1"; }

# links_into_repo <path>: <path> resolves to a real file/dir inside this
# checkout, so an agent writing to it edits git-tracked source directly.
links_into_repo() {
  local real
  [ -e "$1" ] || return 1
  real="$(resolve "$1")"
  case "$real" in "$REPO_ROOT"/*) return 0 ;; *) return 1 ;; esac
}

echo ""
echo "==> seam"
check "\$HOME/.agents is a symlink" test -L "$DEST/.agents"
check "\$HOME/.agents links into this repo" links_into_repo "$DEST/.agents"

# Every agent's instructions file. All but the Claude overlay resolve to the
# one shared agents-source/AGENTS.md.
shared="$(resolve "$SRC/agents-source/AGENTS.md")"
for p in AGENTS.md CLAUDE.md .codex/AGENTS.md .gemini/GEMINI.md .copilot/copilot-instructions.md; do
  check "\$HOME/$p links into this repo" links_into_repo "$DEST/$p"
  check "\$HOME/$p is the shared AGENTS.md" test "$(resolve "$DEST/$p")" = "$shared"
done
check "\$HOME/.claude/CLAUDE.md is the Claude overlay" \
  test "$(resolve "$DEST/.claude/CLAUDE.md")" = "$(resolve "$SRC/agents-source/claude/CLAUDE.md")"
for p in .codex/config.toml .cursor/cli-config.json .cursor/hooks.json .gemini/settings.json; do
  check "\$HOME/$p links into this repo" links_into_repo "$DEST/$p"
done

echo ""
echo "==> skills"
# Codex, Cursor and Gemini scan .agents/skills; Claude and Copilot link to it.
for dir in .agents/skills .claude/skills .copilot/skills; do
  check "\$HOME/$dir resolves" test -d "$DEST/$dir"
  for d in "$SRC"/agents-source/skills/*/; do
    s="$(basename "$d")"
    check "$dir: skill $s links into this repo" links_into_repo "$DEST/$dir/$s/SKILL.md"
  done
done

# Read the manifest once; one name per line.
manifest="$SRC/agents-source/manifest.json"
codex_skills="$(python3 -c 'import json,sys; print("\n".join(json.load(open(sys.argv[1])).get("codex_skills", [])))' "$manifest")"
path_entries="$(python3 -c 'import json,sys; print("\n".join(e["name"] for e in json.load(open(sys.argv[1])).get("path_entries", [])))' "$manifest")"

while IFS= read -r s; do
  [ -n "$s" ] || continue
  check "codex skill $s links into this repo" links_into_repo "$DEST/.codex/skills/$s/SKILL.md"
done <<< "$codex_skills"

echo ""
echo "==> PATH helpers"
while IFS= read -r b; do
  [ -n "$b" ] || continue
  check "$b on \$HOME/.local/bin and executable" test -x "$DEST/.local/bin/$b"
  check "$b links into this repo" links_into_repo "$DEST/.local/bin/$b"
done <<< "$path_entries"

if out="$(HOME="$DEST" "$DEST/.local/bin/agents-hello" 2>&1)"; then
  ok "agents-hello runs"
  for d in "$SRC"/agents-source/skills/*/; do
    s="$(basename "$d")"
    if grep -qx -- "    - $s" <<< "$out"; then ok "agents-hello lists $s"; else bad "agents-hello lists $s"; fi
  done
else
  bad "agents-hello runs: $out"
fi

echo ""
echo "==> hygiene"
# Projected skills must have their private blocks stripped (no marker survives).
if grep -rq '<!-- private' "$DEST/.agents/skills" 2>/dev/null; then
  bad "an un-stripped <!-- private --> block reached a projected skill"
else
  ok "projected skills carry no un-stripped private blocks"
fi

# The run_onchange_ hook must find the templates current on a first apply. A
# warning here means it checked the wrong tree (or dotrig failed outright).
if grep -q 'agent symlink templates' "$LOG"; then
  bad "run_onchange hook warned on a clean apply: $(grep 'agent symlink templates' "$LOG")"
else
  ok "run_onchange hook finds templates current"
fi

# A second apply must be a no-op: nothing left to diff, every target verified.
if [ -z "$(cz diff 2>&1)" ]; then ok "re-apply is a no-op (chezmoi diff empty)"; else bad "chezmoi diff not empty after apply"; fi
check "chezmoi verify passes" cz verify

echo ""
if [ "$fail" -eq 0 ]; then echo "==> stranger simulation PASSED"; else echo "==> stranger simulation FAILED"; exit 1; fi
