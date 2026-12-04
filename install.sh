#!/usr/bin/env bash
# Copies the wp-release-gate skills (and, for Claude Code, the agents) into the folder your AI tool reads.
#
#   bash install.sh <tool> [project folder]     install into one project (default: the current folder)
#   bash install.sh <tool> --global             install for your user, in every project
#
# <tool>: claude, cursor, copilot, codex, antigravity, gemini, windsurf
set -euo pipefail

TOOL="${1:-}"
TARGET="${2:-$PWD}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
	sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
	exit 64
}
[ -n "$TOOL" ] || usage

GLOBAL=0
[ "$TARGET" = "--global" ] && GLOBAL=1
if [ "$GLOBAL" -eq 0 ]; then
	[ -d "$TARGET" ] || { echo "No such folder: $TARGET" >&2; exit 64; }
	TARGET="$(cd "$TARGET" && pwd)"
fi

AGENTS_DIR=""
case "$TOOL" in
	claude)
		if [ "$GLOBAL" -eq 1 ]; then SKILLS_DIR="$HOME/.claude/skills"; AGENTS_DIR="$HOME/.claude/agents"
		else SKILLS_DIR="$TARGET/.claude/skills"; AGENTS_DIR="$TARGET/.claude/agents"; fi ;;
	cursor)
		[ "$GLOBAL" -eq 1 ] && SKILLS_DIR="$HOME/.cursor/skills" || SKILLS_DIR="$TARGET/.cursor/skills" ;;
	copilot)
		[ "$GLOBAL" -eq 1 ] && SKILLS_DIR="$HOME/.copilot/skills" || SKILLS_DIR="$TARGET/.github/skills" ;;
	antigravity)
		[ "$GLOBAL" -eq 1 ] && SKILLS_DIR="$HOME/.gemini/config/skills" || SKILLS_DIR="$TARGET/.agents/skills" ;;
	codex | gemini | windsurf | devin)
		[ "$GLOBAL" -eq 1 ] && SKILLS_DIR="$HOME/.agents/skills" || SKILLS_DIR="$TARGET/.agents/skills" ;;
	*) usage ;;
esac

mkdir -p "$SKILLS_DIR"
for skill in "$HERE"/skills/*/; do
	name="$(basename "$skill")"
	rm -rf "${SKILLS_DIR:?}/$name"
	rsync -a --exclude node_modules "$skill" "$SKILLS_DIR/$name/"
	echo "skill  $SKILLS_DIR/$name"
done
if [ -n "$AGENTS_DIR" ]; then
	mkdir -p "$AGENTS_DIR"
	for agent in "$HERE"/agents/*.md; do
		cp "$agent" "$AGENTS_DIR/"
		echo "agent  $AGENTS_DIR/$(basename "$agent")"
	done
fi
echo
echo "Done. Ask your AI tool: \"Run the release gate on this plugin\" (or \"use the wp-release-gate skill\")."
echo "Before the first run: bash $SKILLS_DIR/wp-plugin-checks/scripts/setup-tools.sh"
