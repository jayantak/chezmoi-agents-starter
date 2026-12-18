#!/usr/bin/env bash
# Run shellcheck on every shell script this repo ships or runs: the repo's own
# scripts, the helper binaries under agents-source/bin, and every chezmoi
# run_* script (rendered first, since shellcheck can't read Go templates).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
SRC="$REPO_ROOT/home"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

files=("$REPO_ROOT/bootstrap.sh")
for f in "$REPO_ROOT"/tests/*.sh "$SRC"/agents-source/bin/*; do
  [ -f "$f" ] || continue
  # Only shell helpers; a fork may drop a binary or a python script in bin/.
  grep -Eq '^#!.*[/ ](ba|z)?sh([[:space:]]|$)' <<< "$(head -n1 "$f")" && files+=("$f")
done

# Render run_* templates with throwaway data so their template expressions
# resolve; the prompts are answered the same way tests/dry-run.sh answers them.
mkdir -p "$TMP/home/.config/chezmoi"
cat > "$TMP/home/.config/chezmoi/chezmoi.toml" <<'EOF'
[data]
    name = "Test User"
    email = "test@example.com"
    github = "testuser"
    useAge = false
EOF
while IFS= read -r -d '' t; do
  out="$TMP/rendered/${t#"$SRC"/}"
  out="${out%.tmpl}"
  mkdir -p "$(dirname "$out")"
  HOME="$TMP/home" chezmoi --source "$REPO_ROOT" execute-template < "$t" > "$out"
  files+=("$out")
done < <(find "$SRC" -path "$SRC/agents-source" -prune -o -name 'run_*' -type f -print0)

echo "==> shellcheck ${#files[@]} scripts"
shellcheck "${files[@]}"
echo "==> lint PASSED"
