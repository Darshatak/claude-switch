#!/bin/bash
# Claude Switch — Unix/macOS/Linux/Raspberry Pi installer
set -e

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

echo ""
echo "Installing claude-switch..."

# Check for Node.js
if ! command -v node &>/dev/null; then
  echo "Error: Node.js is required. Install it from https://nodejs.org"
  exit 1
fi

# Check for npm
if ! command -v npm &>/dev/null; then
  echo "Error: npm is required. It comes with Node.js."
  exit 1
fi

# Install globally from local repo
npm install -g "$REPO_DIR"

echo ""
echo "✓ claude-switch installed!"
echo ""
echo "Get started:"
echo "  claude-switch setup enterprise    # log in with enterprise account"
echo "  claude-switch setup pro           # log in with pro account"
echo "  claude-switch                     # launch Claude"
echo "  claude-switch swap                # toggle accounts"
echo "  claude-switch --help              # show all commands"
echo ""
