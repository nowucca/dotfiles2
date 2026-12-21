#!/usr/bin/env zsh

cd "$(dirname "${(%):-%x}")"

function ensureGitRepo() {
    local repo_url=$1
    local repo_folder=$2
    local dest=~/init/$repo_folder
    if [ -d "$dest/.git" ]; then
        git -C "$dest" pull -q
    elif [ -e "$dest" ]; then
        echo "Skipping $repo_folder: $dest exists but is not a git clone"
    else
        mkdir -p ~/init && git clone -q "$repo_url" "$dest"
    fi
}

# Default Python for python3/python. Installed with uv into ~/.local/bin,
# which path.zsh puts ahead of Homebrew. Other Pythons (e.g. the system 3.9)
# are left alone and stay callable by full path or versioned name.
DEFAULT_PYTHON=3.13

function ensurePython() {
    local uv=${commands[uv]:-}
    [[ -z "$uv" && -x ~/.local/bin/uv ]] && uv=~/.local/bin/uv
    [[ -z "$uv" && -x /opt/homebrew/bin/uv ]] && uv=/opt/homebrew/bin/uv
    if [[ -z "$uv" ]]; then
        echo "Skipping Python $DEFAULT_PYTHON: uv not found (brew install uv)"
        return 0
    fi

    # Idempotent: downloads $DEFAULT_PYTHON only if uv doesn't have it yet.
    # --default also links ~/.local/bin/python3 and ~/.local/bin/python to it
    # (still an experimental uv feature; the env var silences its warning and
    # is ignored by uv versions that don't know it).
    if ! UV_PREVIEW_FEATURES=python-install-default \
        "$uv" python install --quiet --default "$DEFAULT_PYTHON"; then
        echo "Warning: could not install Python $DEFAULT_PYTHON; see the uv error above"
        return 0
    fi

    # uv leaves a python3 it didn't create in place (and says so only without
    # --quiet), so check what python3 now points at.
    local py3="$("$uv" python dir --bin)/python3"
    if [[ "$("$py3" -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null)" != "$DEFAULT_PYTHON" ]]; then
        echo "Warning: $py3 is not Python $DEFAULT_PYTHON and uv won't replace it."
        echo "  To take it over: uv python install --default --force $DEFAULT_PYTHON"
        return 0
    fi
    rehash 2>/dev/null
}

function doIt() {
    echo "Syncing dotfiles..."
    
    # Sync main dotfiles (excluding special directories and files)
    rsync --exclude ".git/" \
        --exclude ".DS_Store" \
        --exclude ".osx" \
        --exclude "bootstrap.sh" \
        --exclude "README.md" \
        --exclude "LICENSE-MIT.txt" \
        --exclude "memory_bank/" \
        -avhq --no-perms . ~
    
    # Ensure required git repos
    ensureGitRepo https://github.com/altercation/solarized.git solarized

    # Ensure the default Python
    ensurePython

    # Give iTerm's default profile the Solarized Dark colors (once per Mac)
    if [[ "$OSTYPE" == darwin* ]]; then
        PATH="$HOME/.local/bin:$PATH" ~/bin/iterm-solarized || echo "Warning: could not set iTerm colors"
    fi
    
    # Reload shell config
    source ~/.zshrc
    
    echo "Done!"
}

function showHelp() {
    echo "Usage: bootstrap.sh [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -f, --force     Skip confirmation prompt"
    echo "  -h, --help      Show this help message"
    echo ""
    echo "The bootstrap script syncs dotfiles from this repo to your home directory."
    echo ""
    echo "For first-time setup:"
    echo "  1. Install Homebrew: /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    echo "  2. Run: ./bootstrap.sh"
    echo "  3. Run: ./brew.sh (optional, installs common tools)"
    echo ""
    echo "Each run also installs Python $DEFAULT_PYTHON with uv (if missing) and makes it"
    echo "the default python3/python. Older Pythons are left installed."
}

# Parse arguments
case "$1" in
    -h|--help)
        showHelp
        exit 0
        ;;
    -f|--force)
        doIt
        ;;
    "")
        read -r "REPLY?This may overwrite existing files in your home directory. Are you sure? (y/n) "
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            doIt
        fi
        ;;
    *)
        echo "Unknown option: $1"
        showHelp
        exit 1
        ;;
esac

unset doIt
unset showHelp
unset ensureGitRepo
unset ensurePython
unset DEFAULT_PYTHON
