#!/usr/bin/env zsh
#
# Completion system configuration - optimized for startup speed
#

# Interactive shells launched without a terminal cannot use completion. Avoid
# unnecessary initialization and credential-file probes in agent subprocesses.
[[ -t 0 && -t 1 ]] || return 0

if is_mac; then
    # Add local completion scripts to FPATH
    fpath=(~/.local/share/zsh/site-functions $fpath)

    # Load homebrew's zsh completions (before compinit)
    if [[ -d "$(brew --prefix)/share/zsh/site-functions" ]] 2>/dev/null; then
        FPATH="$(brew --prefix)/share/zsh/site-functions:${FPATH}"
    fi
fi

# Enable zsh completion system with caching
# Regenerate cache only once per day for better performance
autoload -Uz compinit

# Regenerate the dump if it is more than 24 hours old
_zcompdump="${ZDOTDIR:-$HOME}/.zcompdump"
if [[ -n ${_zcompdump}(#qN.mh+24) ]]; then
    compinit -d "$_zcompdump"
    # compinit only rewrites the dump when fpath changes, so bump its mtime;
    # otherwise every new shell sees it as stale and recompiles.
    touch "$_zcompdump"
    # Pre-compile for faster loading next time. zcompile creates the .zwc
    # read-only (0444), so if another shell starting at the same moment has
    # just created it, skip rather than fail with "can't write zwc file".
    if [[ ! -e "${_zcompdump}.zwc" || -w "${_zcompdump}.zwc" ]]; then
        { zcompile "$_zcompdump" } 2>/dev/null &!
    fi
else
    # Use cached completions
    compinit -C -d "$_zcompdump"
fi
unset _zcompdump

# Completion styling
zstyle ':completion:*' menu select                          # Use menu selection
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'  # Case insensitive
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"    # Colorize completions
zstyle ':completion:*:descriptions' format '%B%d%b'        # Bold descriptions
