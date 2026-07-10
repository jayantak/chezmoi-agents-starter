#!/usr/bin/env bash
# Bootstrap this agents starter on a fresh machine: install chezmoi + the dotrig
# helper CLI, then init + apply this repo. Safe to re-run (each step is guarded).
set -euo pipefail

# Fork this repo and point REPO at your fork (or override: REPO=you/repo ./bootstrap.sh).
REPO="${REPO:-jayantak/chezmoi-agents-starter}"

install_dotrig() {
  command -v dotrig >/dev/null 2>&1 && return 0
  if command -v brew >/dev/null 2>&1; then
    echo "==> Installing dotrig (Homebrew tap)..."
    brew install jayantak/tap/dotrig
  elif command -v cargo >/dev/null 2>&1; then
    echo "==> Installing dotrig (cargo)..."
    cargo install dotrig
  else
    echo "!! Need Homebrew or cargo to install dotrig. See https://github.com/jayantak/dotrig" >&2
    exit 1
  fi
}

case "$(uname -s)" in
  Darwin)
    if ! command -v brew >/dev/null 2>&1; then
      echo "==> Installing Homebrew..."
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
      eval "$(/opt/homebrew/bin/brew shellenv)"
    fi
    command -v chezmoi >/dev/null 2>&1 || { echo "==> Installing chezmoi..."; brew install chezmoi; }
    ;;
  Linux)
    command -v chezmoi >/dev/null 2>&1 || {
      echo "==> Installing chezmoi..."
      sh -c "$(curl -fsSL https://chezmoi.io/get)" -- -b "$HOME/.local/bin"
    }
    ;;
  *)
    echo "!! Unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac

install_dotrig

echo "==> Initializing dotfiles from $REPO ..."
chezmoi init "$REPO" --apply

echo ""
echo "==> Done. Your agent seam is live:"
echo "    ~/.agents            -> this repo's agents-source/"
echo "    ~/AGENTS.md, ~/.claude/skills, ~/.codex/skills  -> into it"
echo "    Try: agents-hello"
