#!/usr/bin/env zsh
# set zsh as the default shell for the current user (also works if this script is run with sudo)
sudo chsh -s /bin/zsh "${SUDO_USER:-$USER}"