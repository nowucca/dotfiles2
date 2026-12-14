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

    # Claude Code skills: Constellize marketplace plugins + nowucca/skills
    ./bin/install-claude-skills.sh || echo "Claude skills install failed; re-run bin/install-claude-skills.sh"
    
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
    echo "Claude Code skills are installed by bin/install-claude-skills.sh (run by bootstrap;"
    echo "needs the claude CLI and GitHub auth for the private nowucca/skills repo)."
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
