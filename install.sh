#!/usr/bin/env bash
set -euo pipefail

# Install the Cerebral skill for Claude Code.
# Usage:
#   ./install.sh            # installs to ~/.claude/skills/cerebral/ (user-level)
#   ./install.sh --project  # installs to ./.claude/skills/cerebral/ (project-level)

SKILL_FILES=("SKILL.md" "SESSIONS.md" "DATA-OPS.md" "WORKFLOWS.md")
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Parse flags
PROJECT_INSTALL=false
for arg in "$@"; do
    case "$arg" in
        --project) PROJECT_INSTALL=true ;;
        -h|--help)
            echo "Usage: $0 [--project]"
            echo "  --project  Install to .claude/skills/cerebral/ in the current directory"
            echo "  (default)  Install to ~/.claude/skills/cerebral/ for all projects"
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
    DEST_DIR=".claude/skills/cerebral"
else
    DEST_DIR="$HOME/.claude/skills/cerebral"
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

echo "Cerebral skill installed to $DEST_DIR"
echo ""
echo "Installed files:"
for file in "${SKILL_FILES[@]}"; do
    echo "  $DEST_DIR/$file"
done
echo ""
echo "Make sure the cerebral CLI is on your PATH and CEREBRAL_API_KEY is set."
