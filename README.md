# claude-switch

Cross-platform Claude account switcher. Seamlessly switch between Enterprise and Pro accounts in one terminal — macOS, Linux, Windows, and Raspberry Pi.

## Install

**macOS / Linux / Raspberry Pi**
```bash
git clone https://github.com/darshatakvyas/claude-switch.git
cd claude-switch
bash install.sh
```

**Windows (PowerShell)**
```powershell
git clone https://github.com/darshatakvyas/claude-switch.git
cd claude-switch
.\install.ps1
```

**Or directly with npm**
```bash
npm install -g .
```

## Setup (once per account)

```bash
claude-switch setup enterprise    # opens browser — log in with enterprise account
claude-switch setup pro           # opens browser — log in with pro account
```

Sessions are saved to `~/.claude-switch/enterprise/` and `~/.claude-switch/pro/`.

## Usage

```bash
claude-switch             # launch Claude with active account
claude-switch swap        # toggle between enterprise ↔ pro
claude-switch status      # show which account is active
claude-switch --help      # show all commands
```

When you hit a rate limit:
```
Ctrl+C → claude-switch swap → claude-switch
```

## How it works

Each account's session is stored in a separate config directory. `CLAUDE_CONFIG_DIR` is set before launching Claude — no re-login needed after initial setup.

| Platform | Config location |
|----------|----------------|
| macOS / Linux | `~/.claude-switch/` |
| Windows | `C:\Users\<you>\.claude-switch\` |
| Raspberry Pi | `~/.claude-switch/` |

## Requirements

- [Node.js](https://nodejs.org) >= 16
- [Claude Code CLI](https://claude.ai/code) installed
