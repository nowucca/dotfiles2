#!/usr/bin/env zsh

echo Installing nowucca dotfiles....
cd "${DOTFILES_DIR:-$HOME/Work/dotfiles}" || exit 1
source bootstrap.sh
echo Installing brew formulae....
cd $HOME
brew bundle Brewfile
echo Installing brew casks....
brew bundle Caskfile
echo "Run . ./.osx to re-initialize OSX tweaks."