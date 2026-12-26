#!/usr/bin/env bash
# Bootstrap this agents starter on a fresh machine: install chezmoi + the dotrig
# helper CLI, then init + apply this repo. Safe to re-run (each step is guarded).
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/jayantak/chezmoi-agents-starter/main/bootstrap.sh)"
#
# Run it with bash, not sh: on Linux `sh` is usually dash, which has no pipefail.
if [ -z "${BASH_VERSION:-}" ]; then
  echo "!! bootstrap.sh needs bash. Re-run it as: bash -c \"\$(curl -fsSL <url>)\"" >&2
  exit 1
fi
set -euo pipefail

# Fork this repo and point REPO at your fork (or override: REPO=you/repo ./bootstrap.sh).
REPO="${REPO:-jayantak/chezmoi-agents-starter}"
BIN_DIR="$HOME/.local/bin"

# chezmoi's Linux installer and the dotrig fallback both land in ~/.local/bin,
# which a fresh shell often doesn't have on PATH yet.
ORIG_PATH="$PATH"
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) export PATH="$BIN_DIR:$PATH" ;; esac

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | awk '{print $1}'
}

# Last resort when there's no brew or cargo: the prebuilt release archive,
# checked against its published sha256.
install_dotrig_prebuilt() {
  local arch os target url tmp
  arch="$(uname -m)"
  os="$(uname -s)"
  case "$arch" in arm64) arch=aarch64 ;; esac
  case "$os" in
    Darwin) target="$arch-apple-darwin" ;;
    Linux) target="$arch-unknown-linux-gnu" ;;
    *) return 1 ;;
  esac
  url="https://github.com/jayantak/dotrig/releases/latest/download/dotrig-$target.tar.xz"
  tmp="$(mktemp -d)"
  echo "==> Installing dotrig ($target prebuilt)..."
  curl -fsSL -o "$tmp/dotrig.tar.xz" "$url" || {
    rm -rf "$tmp"
    return 1
  }
  curl -fsSL -o "$tmp/dotrig.tar.xz.sha256" "$url.sha256" || {
    rm -rf "$tmp"
    return 1
  }
  if [ "$(sha256 "$tmp/dotrig.tar.xz")" != "$(awk '{print $1}' "$tmp/dotrig.tar.xz.sha256")" ]; then
    echo "!! dotrig archive checksum mismatch; not installing it." >&2
    rm -rf "$tmp"
    return 1
  fi
  tar -xJf "$tmp/dotrig.tar.xz" -C "$tmp"
  mkdir -p "$BIN_DIR"
  install -m 0755 "$tmp/dotrig-$target/dotrig" "$BIN_DIR/dotrig"
  rm -rf "$tmp"
}

install_dotrig() {
  command -v dotrig >/dev/null 2>&1 && return 0
  if command -v brew >/dev/null 2>&1; then
    echo "==> Installing dotrig (Homebrew tap)..."
    brew install jayantak/tap/dotrig
  elif command -v cargo >/dev/null 2>&1; then
    echo "==> Installing dotrig (cargo)..."
    cargo install --locked dotrig
  elif ! install_dotrig_prebuilt; then
    echo "!! Could not install dotrig: need Homebrew, cargo, or a GitHub release for $(uname -sm)." >&2
    echo "   See https://github.com/jayantak/dotrig" >&2
    exit 1
  fi
}

case "$(uname -s)" in
  Darwin)
    if ! command -v brew >/dev/null 2>&1; then
      echo "==> Installing Homebrew..."
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
      # Apple silicon installs to /opt/homebrew, Intel to /usr/local.
      for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$b" ]; then
          eval "$("$b" shellenv)"
          break
        fi
      done
    fi
    command -v chezmoi >/dev/null 2>&1 || {
      echo "==> Installing chezmoi..."
      brew install chezmoi
    }
    ;;
  Linux)
    command -v chezmoi >/dev/null 2>&1 || {
      echo "==> Installing chezmoi..."
      sh -c "$(curl -fsSL https://get.chezmoi.io)" -- -b "$BIN_DIR"
    }
    ;;
  *)
    echo "!! Unsupported OS: $(uname -s)" >&2
    exit 1
    ;;
esac

install_dotrig

echo "==> Initializing dotfiles from $REPO ..."
chezmoi init "$REPO" --apply

echo ""
echo "==> Done. Your agent seam is live:"
echo "    ~/.agents            -> this repo's agents-source/"
echo "    ~/AGENTS.md, ~/.claude/skills, ~/.codex/config.toml  -> into it"
echo "    Try: agents-hello"
case ":$ORIG_PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    echo ""
    echo "    $BIN_DIR is not on your shell's PATH yet. Add this to your shell rc:"
    # shellcheck disable=SC2016 # printed for the user to paste, not expanded here
    echo '      export PATH="$HOME/.local/bin:$PATH"'
    ;;
esac
