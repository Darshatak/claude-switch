# claude-switch

Cross-platform Claude account switcher. Seamlessly switch between two accounts in one terminal — macOS, Linux, Windows, and Raspberry Pi.

## Install

**macOS / Linux / Raspberry Pi**
```bash
git clone https://github.com/Darshatak/claude-switch.git
cd claude-switch
bash install.sh
```

**Windows (PowerShell)**
```powershell
git clone https://github.com/Darshatak/claude-switch.git
cd claude-switch
.\install.ps1
```

**Or directly with npm**
```bash
npm install -g .
```

## Setup (once per account)

```bash
claude-switch setup account1    # opens browser — log in with your first account
claude-switch setup account2    # opens browser — log in with your second account
```

Sessions are saved to `~/.claude-switch/account1/` and `~/.claude-switch/account2/`.

> Name them anything you like — `account1`/`account2` are just defaults. The names map to folder names under `~/.claude-switch/`.

## Usage

```bash
claude-switch             # launch Claude with active account
claude-switch swap        # toggle between account1 ↔ account2
claude-switch status      # show which account is active
claude-switch --help      # show all commands
```

When you hit a rate limit:
```
Ctrl+C → claude-switch swap → claude-switch
```

---

## Docker

Run Claude inside any Docker project without baking credentials into the image — sessions are mounted as read-only volumes at runtime.

### Option 1 — Single account (pick one)

Choose either account in `docker-compose.yml`:

```yaml
services:
  app:
    build: .
    environment:
      - CLAUDE_CONFIG_DIR=/claude-config
    volumes:
      - ${HOME}/.claude-switch/account1:/claude-config:ro   # first account
      # - ${HOME}/.claude-switch/account2:/claude-config:ro # second account — uncomment to switch
    stdin_open: true
    tty: true
    command: claude
```

### Option 2 — Both accounts, auto-switch

Mounts both sessions and reads the active account from your host `claude-switch` state:

```yaml
services:
  app:
    build: .
    environment:
      - CLAUDE_CONFIG_DIR=/claude-config
    volumes:
      - ${HOME}/.claude-switch:/claude-switch:ro   # mounts both accounts
    stdin_open: true
    tty: true
    entrypoint: >
      sh -c "
        ACTIVE=$$(cat /claude-switch/active 2>/dev/null || echo account1);
        export CLAUDE_CONFIG_DIR=/claude-switch/$$ACTIVE;
        exec claude
      "
```

Run `claude-switch swap` on your host — the container picks it up automatically on next start.

### Option 3 — Both accounts, choose at runtime via profiles

```yaml
services:
  claude-account1:
    build: .
    environment:
      - CLAUDE_CONFIG_DIR=/claude-config
    volumes:
      - ${HOME}/.claude-switch/account1:/claude-config:ro
    profiles: [account1]
    stdin_open: true
    tty: true
    command: claude

  claude-account2:
    build: .
    environment:
      - CLAUDE_CONFIG_DIR=/claude-config
    volumes:
      - ${HOME}/.claude-switch/account2:/claude-config:ro
    profiles: [account2]
    stdin_open: true
    tty: true
    command: claude
```

```bash
docker compose --profile account1 up   # use first account
docker compose --profile account2 up   # use second account
```

### Add Claude to any existing Dockerfile

Two lines is all you need:

```dockerfile
RUN npm install -g @anthropic-ai/claude-code
ENV CLAUDE_CONFIG_DIR=/claude-config
```

Then add the volume in `docker-compose.yml` — credentials stay on the host, never in the image.

### One-liner (no compose)

```bash
ACTIVE=$(cat ~/.claude-switch/active 2>/dev/null || echo account1)
docker run --rm -it \
  -e CLAUDE_CONFIG_DIR=/claude-config \
  -v ~/.claude-switch/$ACTIVE:/claude-config:ro \
  -v $(pwd):/app -w /app \
  node:22-slim \
  sh -c "npm i -g @anthropic-ai/claude-code -q && claude"
```

---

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
