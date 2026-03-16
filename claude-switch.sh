#!/bin/bash
# Claude Account Switcher — switches between enterprise and pro accounts
# Works with both Claude CLI and Claude Desktop / Cowork mode
#
# Setup (once per account):
#   claude-switch setup enterprise
#   claude-switch setup pro
#
# Daily usage:
#   claude-switch swap          # toggle accounts (applies immediately to ~/.claude.json)
#   claude-switch status        # show active account
#   claude-switch run           # launch Claude CLI with active account
#   claude-switch auto          # launch Claude CLI, auto-swap on rate limit

set -uo pipefail

SWITCH_DIR="$HOME/.claude-switch"
ACTIVE_FILE="$SWITCH_DIR/active"
ENT_DIR="$SWITCH_DIR/enterprise"
PRO_DIR="$SWITCH_DIR/pro"
BACKUP_DIR="$SWITCH_DIR/backups"
CLAUDE_JSON="$HOME/.claude.json"
CLAUDE_DIR="$HOME/.claude"

mkdir -p "$SWITCH_DIR" "$ENT_DIR" "$PRO_DIR" "$BACKUP_DIR"

# ─── helpers ───────────────────────────────────────────────────────────────

get_active() {
  if [ -f "$ACTIVE_FILE" ]; then
    cat "$ACTIVE_FILE"
  else
    echo "enterprise"
  fi
}

set_active() {
  echo "$1" > "$ACTIVE_FILE"
}

get_dir_for() {
  local acct="$1"
  if [ "$acct" = "enterprise" ]; then
    echo "$ENT_DIR"
  else
    echo "$PRO_DIR"
  fi
}

get_opposite() {
  local acct="$1"
  if [ "$acct" = "enterprise" ]; then
    echo "pro"
  else
    echo "enterprise"
  fi
}

# Save current ~/.claude.json into the given account directory
save_current_to() {
  local target_dir="$1"
  # Save .claude.json
  [ -f "$CLAUDE_JSON" ] && cp "$CLAUDE_JSON" "$target_dir/.claude.json"
  # Save settings
  [ -f "$CLAUDE_DIR/settings.json" ] && cp "$CLAUDE_DIR/settings.json" "$target_dir/settings.json"
  [ -f "$CLAUDE_DIR/settings.local.json" ] && cp "$CLAUDE_DIR/settings.local.json" "$target_dir/settings.local.json"
  # Save statsig (usage cache)
  [ -d "$CLAUDE_DIR/statsig" ] && { rsync -a --delete "$CLAUDE_DIR/statsig/" "$target_dir/statsig/" 2>/dev/null || rsync -a "$CLAUDE_DIR/statsig/" "$target_dir/statsig/" 2>/dev/null || true; }
  # Save sessions
  [ -d "$CLAUDE_DIR/sessions" ] && rsync -a "$CLAUDE_DIR/sessions/" "$target_dir/sessions/" 2>/dev/null || true
  # Save MCP auth cache (differs per account)
  [ -f "$CLAUDE_DIR/mcp-needs-auth-cache.json" ] && cp "$CLAUDE_DIR/mcp-needs-auth-cache.json" "$target_dir/mcp-needs-auth-cache.json"
}

# Load account data into ~/.claude.json and ~/.claude/
load_from() {
  local src_dir="$1"
  local acct="$2"

  if [ ! -f "$src_dir/.claude.json" ]; then
    echo "❌ No credentials found for [$acct]. Run: claude-switch setup $acct"
    exit 1
  fi

  # Backup before overwriting
  local ts
  ts=$(date +%Y%m%d-%H%M%S)
  cp "$CLAUDE_JSON" "$BACKUP_DIR/claude.json.$ts" 2>/dev/null || true

  # Apply credentials
  cp "$src_dir/.claude.json" "$CLAUDE_JSON"
  chmod 600 "$CLAUDE_JSON"

  # Apply settings
  [ -f "$src_dir/settings.json" ] && cp "$src_dir/settings.json" "$CLAUDE_DIR/settings.json"
  [ -f "$src_dir/settings.local.json" ] && cp "$src_dir/settings.local.json" "$CLAUDE_DIR/settings.local.json"

  # Apply statsig (usage cache) — fixes incorrect 100% display
  if [ -d "$src_dir/statsig" ]; then
    mkdir -p "$CLAUDE_DIR/statsig"
    rsync -a --delete "$src_dir/statsig/" "$CLAUDE_DIR/statsig/" 2>/dev/null || rsync -a "$src_dir/statsig/" "$CLAUDE_DIR/statsig/" 2>/dev/null || true
  fi

  # Apply sessions (no --delete to avoid permission errors on locked files)
  if [ -d "$src_dir/sessions" ]; then
    mkdir -p "$CLAUDE_DIR/sessions"
    rsync -a "$src_dir/sessions/" "$CLAUDE_DIR/sessions/" 2>/dev/null || true
  fi

  # Apply MCP auth cache
  [ -f "$src_dir/mcp-needs-auth-cache.json" ] && cp "$src_dir/mcp-needs-auth-cache.json" "$CLAUDE_DIR/mcp-needs-auth-cache.json"
}

# ─── commands ─────────────────────────────────────────────────────────────────

case "${1:-run}" in

  setup)
    acct="${2:-enterprise}"
    if [ "$acct" != "enterprise" ] && [ "$acct" != "pro" ]; then
      echo "Usage: claude-switch setup [enterprise|pro]"
      exit 1
    fi
    target_dir=$(get_dir_for "$acct")
    echo "==> Logging into [$acct] account..."
    CLAUDE_CONFIG_DIR="$target_dir" claude auth login
    # Also update ~/.claude.json if this matches active account
    if [ "$(get_active)" = "$acct" ]; then
      load_from "$target_dir" "$acct"
    fi
    echo "✅ [$acct] account saved."
    ;;

  swap|sw|s)
    current=$(get_active)
    target=$(get_opposite "$current")
    current_dir=$(get_dir_for "$current")
    target_dir=$(get_dir_for "$target")

    # Validate target has credentials
    if [ ! -f "$target_dir/.claude.json" ]; then
      echo "❌ [$target] account not set up. Run: claude-switch setup $target"
      exit 1
    fi

    echo "Switching: [$current] → [$target]"

    # 1. Lock in the new active FIRST — so wrapper routes correctly even if rsync stumbles
    set_active "$target"

    # 2. Save current ~/.claude.json state into current account dir
    save_current_to "$current_dir"

    # 3. Apply target account's credentials to ~/.claude.json
    load_from "$target_dir" "$target"

    echo "✅ Active account is now: [$target]"
    echo ""
    echo "  enterprise → darshatakvyas@gmail.com  (godlyalex.online / AWS)"
    echo "  pro        → dev.darshatak@gmail.com  (Stripe Pro)"
    echo ""
    echo "ℹ️  Restart Claude Desktop / Cowork to apply the new account."
    ;;

  status|st)
    active=$(get_active)
    echo "Active account: [$active]"
    echo ""

    # Check actual ~/.claude.json account
    if [ -f "$CLAUDE_JSON" ]; then
      actual_email=$(python3 -c "import json; d=json.load(open('$CLAUDE_JSON')); print(d.get('oauthAccount',{}).get('emailAddress','unknown'))" 2>/dev/null || echo "unknown")
      actual_org=$(python3 -c "import json; d=json.load(open('$CLAUDE_JSON')); print(d.get('oauthAccount',{}).get('organizationName','unknown'))" 2>/dev/null || echo "unknown")
      echo "  Loaded in ~/.claude.json: $actual_email ($actual_org)"
    fi

    echo ""
    for acct in enterprise pro; do
      dir=$(get_dir_for "$acct")
      if [ -f "$dir/.claude.json" ]; then
        email=$(python3 -c "import json; d=json.load(open('$dir/.claude.json')); print(d.get('oauthAccount',{}).get('emailAddress','?'))" 2>/dev/null || echo "?")
        org=$(python3 -c "import json; d=json.load(open('$dir/.claude.json')); print(d.get('oauthAccount',{}).get('organizationName','?'))" 2>/dev/null || echo "?")
        marker="○"
        [ "$acct" = "$active" ] && marker="●"
        echo "  $marker $acct: $email ($org)"
      else
        echo "  ○ $acct: not set up — run: claude-switch setup $acct"
      fi
    done
    echo ""

    # Warn if state is inconsistent
    if [ -f "$CLAUDE_JSON" ]; then
      actual_email=$(python3 -c "import json; d=json.load(open('$CLAUDE_JSON')); print(d.get('oauthAccount',{}).get('emailAddress',''))" 2>/dev/null || echo "")
      active_dir=$(get_dir_for "$active")
      if [ -f "$active_dir/.claude.json" ]; then
        active_email=$(python3 -c "import json; d=json.load(open('$active_dir/.claude.json')); print(d.get('oauthAccount',{}).get('emailAddress',''))" 2>/dev/null || echo "")
        if [ "$actual_email" != "$active_email" ]; then
          echo "  ⚠️  WARNING: ~/.claude.json has [$actual_email] but active is set to [$active]"
          echo "     Run 'claude-switch apply' to fix."
        fi
      fi
    fi
    ;;

  apply)
    # Force-apply the active account's credentials to ~/.claude.json
    active=$(get_active)
    active_dir=$(get_dir_for "$active")
    echo "Applying [$active] credentials to ~/.claude.json..."
    load_from "$active_dir" "$active"
    echo "✅ Done. Active: [$active]"
    echo "ℹ️  Restart Claude Desktop / Cowork to apply."
    ;;

  run|r|"")
    # Launch Claude CLI with active account via CLAUDE_CONFIG_DIR
    acct=$(get_active)
    config_dir=$(get_dir_for "$acct")
    echo "Starting Claude as [$acct]..."
    echo "Tip: Exit claude, then run 'claude-switch swap' to switch accounts"
    echo ""
    CLAUDE_CONFIG_DIR="$config_dir" claude "${@:2}"
    ;;

  auto)
    # Auto-retry: run claude, if rate-limited swap and rerun
    MAX_SWAPS=3
    swaps=0
    while [ $swaps -lt $MAX_SWAPS ]; do
      acct=$(get_active)
      config_dir=$(get_dir_for "$acct")
      echo "[$acct] Starting Claude..."

      CLAUDE_CONFIG_DIR="$config_dir" claude "${@:2}" 2>&1 | tee /tmp/claude-switch-output.log
      exit_code=${PIPESTATUS[0]}

      if grep -qi "rate.limit\|usage.limit\|limit.reached\|too.many.requests\|exceeded.*limit" /tmp/claude-switch-output.log 2>/dev/null; then
        echo ""
        echo "⚡ Rate limit detected on [$acct]. Swapping..."
        "$0" swap
        swaps=$((swaps + 1))
        echo "Continuing with [$(get_active)]..."
        echo ""
        continue
      fi

      break
    done

    if [ $swaps -ge $MAX_SWAPS ]; then
      echo "Both accounts hit limits. Try again later."
    fi
    ;;

  help|h|-h|--help)
    cat <<'EOF'
Claude Account Switcher
  enterprise: darshatakvyas@gmail.com (godlyalex.online / AWS Marketplace)
  pro:        dev.darshatak@gmail.com (Stripe Pro)

First-time setup (once per account):
  claude-switch setup enterprise   # login to enterprise account
  claude-switch setup pro          # login to pro account

Daily usage:
  claude-switch                    # launch Claude CLI with active account
  claude-switch swap               # toggle account (updates ~/.claude.json)
  claude-switch status             # show which account is active & loaded
  claude-switch apply              # re-apply active account to ~/.claude.json
  claude-switch auto               # auto-swap on rate limit (CLI only)
  claude-switch run -- -p 'prompt' # pass args to claude CLI

Shortcuts: swap=sw=s, status=st, run=r

Note: After swap, restart Claude Desktop / Cowork for the change to take effect.

zshrc wrapper (add to ~/.zshrc for automatic Keychain routing):
  claude() {
    local active="enterprise"
    local switch_dir="$HOME/.claude-switch"
    [ -f "$switch_dir/active" ] && active=$(cat "$switch_dir/active")
    local config_dir
    if [ "$active" = "enterprise" ]; then
      config_dir="$switch_dir/enterprise"
    else
      config_dir="$switch_dir/pro"
    fi
    CLAUDE_CONFIG_DIR="$config_dir" command claude "$@"
  }
EOF
    ;;

  *)
    config_dir=$(get_dir_for "$(get_active)")
    echo "[$(get_active)] Running: claude $*"
    CLAUDE_CONFIG_DIR="$config_dir" claude "$@"
    ;;

esac
