#!/usr/bin/env bash
# Stranger simulation: init + apply this repo into a throwaway HOME with the
# prompts pre-answered, then assert the agent seam resolves — including the four
# example skills. This is what CI runs and what a first-time clone must satisfy.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$(mktemp -d)"

echo "==> chezmoi init --apply into $DEST"
# chezmoi's --prompt* flags are keyed by the prompt TEXT (kept in sync with
# .chezmoi.toml.tmpl). useAge=false skips the age-recipient prompt.
LOG="$DEST.log"
trap 'rm -rf "$DEST" "$LOG"' EXIT
HOME="$DEST" chezmoi init --source "$REPO_ROOT" --apply < /dev/null \
  --promptString "Full name (git author, identity)=Test User" \
  --promptString "Primary email (git author, identity)=test@example.com" \
  --promptString "GitHub username=testuser" \
  --promptBool "Set up age-encrypted secrets (needs an age key at ~/.config/chezmoi/key.txt)=false" \
  2>&1 | tee "$LOG"

fail=0
ok()   { echo "  ok   $1"; }
bad()  { echo "  FAIL $1"; fail=1; }

# ~/.agents is the wholesale symlink into agents-source/
[ -L "$DEST/.agents" ] && [ -d "$DEST/.agents" ] && ok "~/.agents links into agents-source" \
  || bad "~/.agents missing or dangling"

# ~/AGENTS.md and ~/CLAUDE.md resolve
[ -f "$DEST/AGENTS.md" ] && ok "~/AGENTS.md resolves" || bad "~/AGENTS.md missing"
[ -f "$DEST/CLAUDE.md" ] && ok "~/CLAUDE.md resolves" || bad "~/CLAUDE.md missing"

# Claude skills dir points at ~/.agents/skills and the four examples load
[ -d "$DEST/.claude/skills" ] && ok "~/.claude/skills resolves" || bad "~/.claude/skills missing"
for s in dispatch handoff linear-ticket stack; do
  [ -f "$DEST/.claude/skills/$s/SKILL.md" ] && ok "skill $s loads" || bad "skill $s missing"
done

# Codex sees the skills + config
[ -f "$DEST/.codex/config.toml" ] && ok "~/.codex/config.toml resolves" || bad "~/.codex/config.toml missing"
[ -f "$DEST/.codex/skills/dispatch/SKILL.md" ] && ok "codex skill dispatch loads" || bad "codex skill dispatch missing"

# Helper binary landed on PATH
[ -x "$DEST/.local/bin/agents-hello" ] && ok "agents-hello on ~/.local/bin" || bad "agents-hello missing"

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

echo ""
if [ "$fail" -eq 0 ]; then echo "==> stranger simulation PASSED"; else echo "==> stranger simulation FAILED"; exit 1; fi
