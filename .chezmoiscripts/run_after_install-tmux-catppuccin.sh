#!/usr/bin/env bash
# Clone catppuccin/tmux plugin if not already present.
CATPPUCCIN_DIR="$HOME/.config/tmux/plugins/catppuccin"
CATPPUCCIN_TAG="v2.1.3"

if [ ! -d "$CATPPUCCIN_DIR" ]; then
    echo "==> tmux theme: cloning catppuccin ${CATPPUCCIN_TAG} into ${CATPPUCCIN_DIR} (no sudo)"
    git -c advice.detachedHead=false clone -q --depth 1 --branch "$CATPPUCCIN_TAG" \
        https://github.com/catppuccin/tmux.git "$CATPPUCCIN_DIR" ||
        echo "Could not install it; 'chezmoi apply' tries again." >&2
fi
