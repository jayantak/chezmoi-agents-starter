#!/usr/bin/env bats

# agents-hello, the example PATH helper: run against a throwaway $HOME.

setup() {
  ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  HELLO="$ROOT/home/agents-source/bin/agents-hello"
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
}

@test "agents-hello is executable (symlinked helpers need the bit in git)" {
  [ -x "$HELLO" ]
}

@test "on an empty HOME it reports every agent path missing and exits 1" {
  run "$HELLO"
  [ "$status" -eq 1 ]
  [[ "$output" == *"not linked yet"* ]]
  [[ "$output" == *"missing  ~/AGENTS.md"* ]]
  [[ "$output" == *"missing  ~/.gemini/GEMINI.md"* ]]
}

@test "a dangling link is reported as dangling, not missing" {
  ln -s "$HOME/nowhere" "$HOME/AGENTS.md"
  run "$HELLO"
  [ "$status" -eq 1 ]
  [[ "$output" == *"dangling ~/AGENTS.md -> $HOME/nowhere"* ]]
}
