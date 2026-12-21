#!/usr/bin/env zsh

# Install command-line tools using Homebrew.

# Make sure we’re using the latest Homebrew.
brew update

# Upgrade any already-installed formulae.
brew upgrade

# Save Homebrew’s installed location.
BREW_PREFIX=$(brew --prefix)

# Install GNU core utilities (those that come with macOS are outdated).
# Don’t forget to add `$(brew --prefix coreutils)/libexec/gnubin` to `$PATH`.
brew install coreutils
ln -s "${BREW_PREFIX}/bin/gsha256sum" "${BREW_PREFIX}/bin/sha256sum"

# Install some other useful utilities like `sponge`.
brew install moreutils
# Install GNU `find`, `locate`, `updatedb`, and `xargs`, `g`-prefixed.
brew install findutils
# Install GNU `sed`, `g`-prefixed.
# To use it as `sed`, add `$(brew --prefix gnu-sed)/libexec/gnubin` to `$PATH`.
brew install gnu-sed
# Install a modern version of Zsh.
brew install zsh
brew install zsh-completions

# Switch to using brew-installed zsh as default shell
if ! fgrep -q "${BREW_PREFIX}/bin/zsh" /etc/shells; then
  echo "${BREW_PREFIX}/bin/zsh" | sudo tee -a /etc/shells;
  chsh -s "${BREW_PREFIX}/bin/zsh";
fi;

# Install `wget` with IRI support.
brew install wget 

# Install GnuPG to enable PGP-signing commits.
brew install gnupg

# Install more recent versions of some macOS tools.
brew install vim
brew install grep
brew install openssh
brew install openssl
brew install screen
brew install php
brew install gmp

# Install font tools.
# Full tap names are needed: Homebrew 6+ refuses short names from untrusted taps.
brew install bramstein/webfonttools/sfnt2woff
brew install bramstein/webfonttools/sfnt2woff-zopfli
brew install woff2

# Install some CTF tools; see https://github.com/ctfs/write-ups.
brew install aircrack-ng
brew install bfg
brew install binutils
brew install binwalk
brew install cifer
brew install dex2jar
brew install dns2tcp
brew install fcrackzip
brew install foremost
brew install hydra
brew install john
brew install knock
brew install netpbm
brew install nmap
brew install pngcheck
brew install socat
brew install sqlmap
brew install tcpflow
brew install tcpreplay
brew install ucspi-tcp # `tcpserver` etc.
brew install xpdf
brew install xz

# Install Kotlin
brew install kotlin

# Install other useful binaries.
brew install ack
#brew install exiv2
brew install git
brew install git-lfs
brew install --cask git-credential-manager
brew install gs
brew install imagemagick
brew install lua
brew install lynx
brew install p7zip
brew install pigz
brew install pv
brew install rename
brew install rlwrap
brew install ssh-copy-id
brew install tree
brew install vbindiff
brew install zopfli

# Install my binaries.
brew install maven
brew install node
brew install wireshark
brew install docker
brew install docker-machine
brew install id3lib
brew install xmlstarlet
brew install gpg
brew install ag
brew install gradle
brew install lz4
brew install jq
brew install rpm
brew install golang

# Install my cask-based binaries.
brew install --cask alfred
brew install --cask hazel
brew install --cask perforce
brew install --cask p4v
brew install --cask github 
brew install --cask google-chrome 
brew install --cask slack
brew install --cask imageoptim 
brew install --cask iterm2 
brew install --cask macvim-app
brew install --cask opera 
brew install --cask sublime-text 
brew install --cask the-unarchiver 
brew install --cask thunderbird 
brew install --cask transmission 
brew install --cask ukelele 
brew install --cask virtualbox 
brew install --cask vlc 

brew install --cask gimp
brew install --cask kdiff3

brew install --cask windows-app

brew install --cask little-snitch
brew install --cask micro-snitch

# Security tool
brew install --cask zap

#Ext4
brew install --cask macfuse
brew install gromgit/fuse/ext4fuse-mac

#Utilities
brew install dos2unix
brew install bzip2
brew install libmaxminddb

# GPG suite
brew install --cask gpg-suite

# TCL 
brew install tcl-tk

#Java
brew install jenv

#Github
brew install gh

# Blockchain
#brew tap paritytech/paritytech

# MYSQL
brew install mysql
brew install --cask mysqlworkbench
#brew install parity --stable

#GRPC 
brew install grpcurl
brew install grpcui

#Cloudfare
brew install cloudflared

# Terraform (HashiCorp's tap; homebrew-core stopped shipping it after the license change)
brew tap hashicorp/tap
brew install hashicorp/tap/terraform

#Tailscale network 
brew install --cask tailscale-app

# LaTeX for Mac
brew install --cask mactex 
brew install --cask docker-desktop

#Powershell for Mac
brew install powershell

#Security
brew install dependency-check

# Google Builds
brew install bazel

# Graphite
brew install withgraphite/tap/graphite

# Google Workspace CLI
npm install -g @googleworkspace/cli

# Remove outdated versions from the cellar.
brew cleanup
