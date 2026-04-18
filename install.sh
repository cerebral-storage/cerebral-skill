#!/usr/bin/env bash
set -euo pipefail

# Install the Tilde skill for Claude Code.
# Usage:
#   ./install.sh            # installs to ~/.claude/skills/tilde/ (user-level)
#   ./install.sh --project  # installs to ./.claude/skills/tilde/ (project-level)

SKILL_FILES=("SKILL.md" "SANDBOXES.md" "COMMANDS.md" "WORKFLOWS.md")
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Parse flags
PROJECT_INSTALL=false
for arg in "$@"; do
    case "$arg" in
        --project) PROJECT_INSTALL=true ;;
        -h|--help)
            echo "Usage: $0 [--project]"
            echo "  --project  Install to .claude/skills/tilde/ in the current directory"
            echo "  (default)  Install to ~/.claude/skills/tilde/ for all projects"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            echo "Usage: $0 [--project]" >&2
            exit 1
            ;;
    esac
done

if [ "$PROJECT_INSTALL" = true ]; then
    DEST_DIR=".claude/skills/tilde"
else
    DEST_DIR="$HOME/.claude/skills/tilde"
fi

# Create destination directory
mkdir -p "$DEST_DIR"

# Copy skill files
for file in "${SKILL_FILES[@]}"; do
    src="$SCRIPT_DIR/$file"
    if [ ! -f "$src" ]; then
        echo "Error: $file not found in $SCRIPT_DIR" >&2
        exit 1
    fi
    cp "$src" "$DEST_DIR/$file"
done

echo "Tilde skill installed to $DEST_DIR"
echo ""
echo "Installed files:"
for file in "${SKILL_FILES[@]}"; do
    echo "  $DEST_DIR/$file"
done
echo ""
echo "Make sure the tilde CLI is on your PATH and TILDE_API_KEY is set."
