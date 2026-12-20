#!/usr/bin/env bash
# Install chezmoi if needed, then apply the dotfiles. chezmoi's own scripts
# (.chezmoiscripts) install everything else. Run from a checkout, this uses that
# checkout; otherwise it clones from GitHub.
set -euo pipefail

if ! command -v chezmoi >/dev/null; then
    export PATH="$HOME/.local/bin:$PATH"
    command -v chezmoi >/dev/null || sh -c "$(curl -fsSL https://get.chezmoi.io)" -- -b "$HOME/.local/bin"
fi

dir="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd -P)"
if [ -f "$dir/.chezmoi.toml.tmpl" ]; then
    exec chezmoi init --apply --source="$dir"
fi
exec chezmoi init --apply ghaith/dotfiles
