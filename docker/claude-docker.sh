#!/bin/bash
# Run Claude CLI inside Docker using your active claude-switch account
# Usage: ./claude-docker.sh [claude args...]
# Example: ./claude-docker.sh -p "explain this codebase"

set -e

SWITCH_DIR="$HOME/.claude-switch"
ACTIVE_FILE="$SWITCH_DIR/active"

# Read which account is active
ACTIVE=$(cat "$ACTIVE_FILE" 2>/dev/null || echo "enterprise")
CONFIG_DIR="$SWITCH_DIR/$ACTIVE"

if [ ! -d "$CONFIG_DIR" ] || [ -z "$(ls -A "$CONFIG_DIR" 2>/dev/null)" ]; then
  echo "⚠  Account '$ACTIVE' is not set up."
  echo "   Run: claude-switch setup $ACTIVE"
  exit 1
fi

echo "[Docker] Using account: $ACTIVE"

docker run --rm -it \
  -e CLAUDE_CONFIG_DIR=/claude-config \
  -v "$CONFIG_DIR:/claude-config:ro" \
  -v "$(pwd):/app" \
  -w /app \
  node:22-slim \
  sh -c "npm install -g @anthropic-ai/claude-code -q && claude $*"
