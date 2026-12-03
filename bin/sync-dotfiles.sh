#!/usr/bin/env zsh

echo Installing nowucca dotfiles....
cd "${DOTFILES_DIR:-$HOME/Work/dotfiles}" || exit 1
source bootstrap.sh
echo
echo "Next steps (run these yourself):"
echo "  1. Install tools:            $PWD/brew.sh"
echo "  2. Apply macOS tweaks:       zsh $PWD/.macos"
