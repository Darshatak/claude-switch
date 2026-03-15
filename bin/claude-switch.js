#!/usr/bin/env node
'use strict';

const os = require('os');
const path = require('path');
const fs = require('fs');
const { spawnSync } = require('child_process');

// ─── Config paths ────────────────────────────────────────────────────────────
const SWITCH_DIR = path.join(os.homedir(), '.claude-switch');
const ACTIVE_FILE = path.join(SWITCH_DIR, 'active');
const ACCOUNTS = {
  account1: path.join(SWITCH_DIR, 'account1'),
  account2: path.join(SWITCH_DIR, 'account2'),
};

// Ensure dirs exist on first run
Object.values(ACCOUNTS).forEach(d => fs.mkdirSync(d, { recursive: true }));

// ─── Platform detection ───────────────────────────────────────────────────────
const IS_WIN = process.platform === 'win32';
// On Windows Claude Code installs as claude.cmd
const CLAUDE_CMD = IS_WIN ? 'claude.cmd' : 'claude';

// ─── Helpers ─────────────────────────────────────────────────────────────────
function getActive() {
  try { return fs.readFileSync(ACTIVE_FILE, 'utf8').trim(); }
  catch { return 'account1'; }
}

function setActive(acct) {
  fs.writeFileSync(ACTIVE_FILE, acct, 'utf8');
}

function isConfigured(acct) {
  try { return fs.readdirSync(ACCOUNTS[acct]).length > 0; }
  catch { return false; }
}

function runClaude(args, acct) {
  acct = acct || getActive();
  const env = { ...process.env, CLAUDE_CONFIG_DIR: ACCOUNTS[acct] };
  const result = spawnSync(CLAUDE_CMD, args, {
    stdio: 'inherit',
    env,
    shell: IS_WIN,
  });
  process.exitCode = result.status ?? 0;
}

function printStatus() {
  const active = getActive();
  console.log(`\nActive: ${active.toUpperCase()}\n`);
  for (const name of ['account1', 'account2']) {
    const ok    = isConfigured(name);
    const dot   = ok ? '●' : '○';
    const note  = ok ? '(configured)' : `(not setup — run: claude-switch setup ${name})`;
    const arrow = name === active ? ' ← active' : '';
    console.log(`  ${dot}  ${name.padEnd(12)} ${note}${arrow}`);
  }
  console.log(`\nConfig dir: ${SWITCH_DIR}`);
  console.log(`Platform:   ${process.platform} (${os.arch()})\n`);
}

function printHelp() {
  console.log(`
Claude Account Switcher  v1.0.0
Cross-platform — macOS · Linux · Windows · Raspberry Pi

FIRST-TIME SETUP (run once per account):
  claude-switch setup account1      Log in with your first account
  claude-switch setup account2      Log in with your second account

DAILY USAGE:
  claude-switch                     Launch Claude (active account)
  claude-switch swap                Toggle between account1 ↔ account2
  claude-switch status              Show which account is active

PASSING ARGS TO CLAUDE:
  claude-switch -- -p "prompt"      Run with a prompt
  claude-switch -- --model claude-opus-4-6

SHORTCUTS:  swap = sw = s    status = st

HOW IT WORKS:
  Each account's session is stored in a separate directory:
    ~/.claude-switch/account1/
    ~/.claude-switch/account2/
  The CLAUDE_CONFIG_DIR env var is set before launching Claude,
  so no re-login is needed after initial setup. Works identically
  on macOS, Linux, Windows (PowerShell), and ARM (Raspberry Pi).
`.trim());
}

// ─── Command dispatch ─────────────────────────────────────────────────────────
const [,, cmd = '', ...rest] = process.argv;

switch (cmd.toLowerCase()) {

  case 'setup': {
    const acct = (rest[0] || 'account1').toLowerCase();
    if (!ACCOUNTS[acct]) {
      console.error(`Unknown account "${acct}". Valid values: account1, account2`);
      process.exit(1);
    }
    console.log(`\nOpening browser to log into ${acct.toUpperCase()} account...\n`);
    runClaude(['auth', 'login'], acct);
    console.log(`\n✓ ${acct} session saved to: ${ACCOUNTS[acct]}\n`);
    break;
  }

  case 'swap':
  case 'sw':
  case 's': {
    const next = getActive() === 'account1' ? 'account2' : 'account1';
    setActive(next);
    console.log(`✓ Switched to: ${next.toUpperCase()}`);
    if (!isConfigured(next)) {
      console.log(`  ⚠  Not set up yet. Run: claude-switch setup ${next}`);
    }
    break;
  }

  case 'status':
  case 'st': {
    printStatus();
    break;
  }

  case 'help':
  case '-h':
  case '--help': {
    printHelp();
    break;
  }

  case '':
  case 'run':
  case 'r': {
    const acct = getActive();
    if (!isConfigured(acct)) {
      console.error(`\n⚠  Account "${acct}" is not configured yet.\n   Run: claude-switch setup ${acct}\n`);
      process.exit(1);
    }
    console.log(`[${acct.toUpperCase()}] Starting Claude...`);
    console.log(`Tip: Ctrl+C → claude-switch swap → claude-switch  (to switch accounts)\n`);
    runClaude(rest);
    break;
  }

  default: {
    // Forward unknown commands directly to Claude with active account env
    runClaude([cmd, ...rest]);
    break;
  }
}
