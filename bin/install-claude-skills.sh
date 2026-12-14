#!/usr/bin/env bash
# Install Steven's Claude Code skills on this machine. Safe to re-run.
#
#   1. The Constellize marketplace (constellize/constellize-plugins-official)
#      and all 7 of its plugins (78 skills, 14 agents), at user scope.
#   2. nowucca/skills (private), cloned to ~/init/nowucca-skills and each
#      skill folder symlinked into ~/.claude/skills/.
#
# Overrides (env vars):
#   CONSTELLIZE_MARKETPLACE  source for the marketplace (default: constellize/constellize-plugins-official,
#                            which follows main / 2.0; use constellize/constellize-plugins-official#v1 for 1.x)
#   CONSTELLIZE_PLUGINS      space-separated plugin list (default: all 7)
#   NOWUCCA_SKILLS_URL       git URL for nowucca/skills (default: https; use git@github.com:nowucca/skills.git for SSH)
#   SKIP_CONSTELLIZE=1 / SKIP_NOWUCCA_SKILLS=1   skip a part

set -u

MARKETPLACE_SOURCE="${CONSTELLIZE_MARKETPLACE:-constellize/constellize-plugins-official}"
MARKETPLACE_NAME="constellize-plugins-official"
PLUGINS="${CONSTELLIZE_PLUGINS:-constellize-harness constellize-memory constellize-design constellize-craft constellize-deliver constellize-grow constellize-feature}"
SKILLS_URL="${NOWUCCA_SKILLS_URL:-https://github.com/nowucca/skills.git}"
SKILLS_CLONE="$HOME/init/nowucca-skills"
SKILLS_DIR="$HOME/.claude/skills"

say()  { printf '[claude-skills] %s\n' "$*"; }
warn() { printf '[claude-skills] WARNING: %s\n' "$*" >&2; }

install_constellize() {
	if ! command -v claude >/dev/null 2>&1; then
		warn "claude CLI not found; skipping Constellize plugins (install Claude Code, then re-run this script)"
		return 0
	fi

	if claude plugin marketplace list 2>/dev/null | grep -q "$MARKETPLACE_NAME"; then
		say "updating marketplace $MARKETPLACE_NAME"
		claude plugin marketplace update "$MARKETPLACE_NAME" >/dev/null || warn "marketplace update failed"
	else
		say "adding marketplace $MARKETPLACE_SOURCE"
		claude plugin marketplace add "$MARKETPLACE_SOURCE" || { warn "could not add marketplace"; return 0; }
	fi

	local installed plugin
	installed="$(claude plugin list 2>/dev/null)"
	for plugin in $PLUGINS; do
		if printf '%s' "$installed" | grep -q "$plugin@$MARKETPLACE_NAME"; then
			say "already installed: $plugin"
		else
			say "installing $plugin"
			claude plugin install "$plugin@$MARKETPLACE_NAME" --scope user || warn "install failed: $plugin"
		fi
	done
}

install_nowucca_skills() {
	if [ -d "$SKILLS_CLONE/.git" ]; then
		say "pulling nowucca/skills"
		git -C "$SKILLS_CLONE" pull -q --ff-only || warn "git pull failed in $SKILLS_CLONE"
	else
		say "cloning nowucca/skills to $SKILLS_CLONE"
		mkdir -p "$(dirname "$SKILLS_CLONE")"
		git clone -q "$SKILLS_URL" "$SKILLS_CLONE" || {
			warn "could not clone $SKILLS_URL (private repo: sign in with 'gh auth login' or set NOWUCCA_SKILLS_URL to an SSH URL)"
			return 0
		}
	fi

	mkdir -p "$SKILLS_DIR"
	local skill name target
	for skill in "$SKILLS_CLONE"/*/; do
		[ -f "$skill/SKILL.md" ] || continue
		name="$(basename "$skill")"
		target="$SKILLS_DIR/$name"
		if [ -L "$target" ]; then
			ln -sfn "${skill%/}" "$target"
		elif [ -e "$target" ]; then
			warn "$target exists and is not a symlink; leaving it alone"
			continue
		else
			ln -s "${skill%/}" "$target"
		fi
		say "linked skill: $name"
	done
}

[ "${SKIP_CONSTELLIZE:-0}" = 1 ] || install_constellize
[ "${SKIP_NOWUCCA_SKILLS:-0}" = 1 ] || install_nowucca_skills
say "done"
