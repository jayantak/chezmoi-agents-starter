#!/usr/bin/env bats

# Behavior tests for bootstrap.sh. Every external command it reaches for
# (uname, curl, chezmoi, dotrig) is a stub on PATH, so nothing is downloaded
# or installed and the real $HOME is never touched.

setup() {
  ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  STUBS="$BATS_TEST_TMPDIR/stubs"
  export HOME="$BATS_TEST_TMPDIR/home"
  export CALLS="$BATS_TEST_TMPDIR/calls"
  mkdir -p "$STUBS" "$HOME"
  : > "$CALLS"

  stub uname '
case "${1:-}" in
  -s) echo Linux ;;
  -m) echo x86_64 ;;
  -sm) echo "Linux x86_64" ;;
  *) echo Linux ;;
esac'
  stub chezmoi 'echo "chezmoi $*" >> "$CALLS"'
  # No brew, no cargo: only the stubs plus the system's coreutils.
  export PATH="$STUBS:/usr/bin:/bin"
}

# stub <name> <body>: an executable on PATH running <body> under bash.
stub() {
  printf '#!/usr/bin/env bash\n%s\n' "$2" > "$STUBS/$1"
  chmod +x "$STUBS/$1"
}

# A fake release archive laid out like cargo-dist's, plus its .sha256 file.
fake_release() {
  local d="$BATS_TEST_TMPDIR/release"
  mkdir -p "$d/dotrig-x86_64-unknown-linux-gnu"
  printf '#!/bin/sh\necho "dotrig $*" >> "$CALLS"\n' > "$d/dotrig-x86_64-unknown-linux-gnu/dotrig"
  chmod +x "$d/dotrig-x86_64-unknown-linux-gnu/dotrig"
  tar -cJf "$d/archive.tar.xz" -C "$d" dotrig-x86_64-unknown-linux-gnu
  local sum
  sum="$( (sha256sum "$d/archive.tar.xz" 2>/dev/null || shasum -a 256 "$d/archive.tar.xz") | awk '{print $1}')"
  echo "${1:-$sum} *archive.tar.xz" > "$d/archive.sha256"
  # curl stub: -o <file> <url>; serve the archive or its checksum by URL.
  stub curl '
out=""; url=""
while [ $# -gt 0 ]; do
  case "$1" in -o) out="$2"; shift 2 ;; -*) shift ;; *) url="$1"; shift ;; esac
done
echo "curl $url" >> "$CALLS"
case "$url" in
  *.sha256) cp "'"$d"'/archive.sha256" "$out" ;;
  *.tar.xz) cp "'"$d"'/archive.tar.xz" "$out" ;;
  *) exit 22 ;;
esac'
}

@test "refuses to run under a shell that isn't bash" {
  command -v dash >/dev/null || skip "dash not installed"
  run dash "$ROOT/bootstrap.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"needs bash"* ]]
  [ ! -s "$CALLS" ]
}

@test "applies the default repo when chezmoi and dotrig are present" {
  stub dotrig 'echo "dotrig $*" >> "$CALLS"'
  run bash "$ROOT/bootstrap.sh"
  [ "$status" -eq 0 ]
  grep -Fxq "chezmoi init jayantak/chezmoi-agents-starter --apply" "$CALLS"
}

@test "REPO overrides which repo gets applied" {
  stub dotrig ':'
  REPO=someone/their-fork run bash "$ROOT/bootstrap.sh"
  [ "$status" -eq 0 ]
  grep -Fxq "chezmoi init someone/their-fork --apply" "$CALLS"
}

@test "warns when ~/.local/bin is not on the caller's PATH" {
  stub dotrig ':'
  run bash "$ROOT/bootstrap.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"is not on your shell's PATH yet"* ]]
}

@test "no PATH warning when ~/.local/bin is already on PATH" {
  stub dotrig ':'
  PATH="$HOME/.local/bin:$PATH" run bash "$ROOT/bootstrap.sh"
  [ "$status" -eq 0 ]
  [[ "$output" != *"is not on your shell's PATH yet"* ]]
}

@test "without brew or cargo, installs the checksummed dotrig release into ~/.local/bin" {
  fake_release
  run bash "$ROOT/bootstrap.sh"
  [ "$status" -eq 0 ]
  [ -x "$HOME/.local/bin/dotrig" ]
  grep -q 'curl https://github.com/jayantak/dotrig/releases/latest/download/dotrig-x86_64-unknown-linux-gnu.tar.xz$' "$CALLS"
  grep -Fxq "chezmoi init jayantak/chezmoi-agents-starter --apply" "$CALLS"
}

@test "a dotrig release with the wrong checksum is not installed" {
  fake_release 0000000000000000000000000000000000000000000000000000000000000000
  run bash "$ROOT/bootstrap.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *"checksum mismatch"* ]]
  [ ! -e "$HOME/.local/bin/dotrig" ]
  ! grep -q '^chezmoi init' "$CALLS"
}
