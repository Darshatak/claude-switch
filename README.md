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

## Docker

Run Claude inside any Docker project without baking credentials into the image — sessions are mounted as read-only volumes at runtime.

### Option 1 — Single account (enterprise or pro)

Pick one account in `docker-compose.yml`:

```yaml
services:
  app:
    build: .
    environment:
      - CLAUDE_CONFIG_DIR=/claude-config
    volumes:
      - ${HOME}/.claude-switch/enterprise:/claude-config:ro   # enterprise
      # - ${HOME}/.claude-switch/pro:/claude-config:ro        # or pro — uncomment to switch
    stdin_open: true
    tty: true
    command: claude
```

### Option 2 — Both accounts, auto-switch on rate limit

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
        ACTIVE=$$(cat /claude-switch/active 2>/dev/null || echo enterprise);
        export CLAUDE_CONFIG_DIR=/claude-switch/$$ACTIVE;
        exec claude
      "
```

Run `claude-switch swap` on your host to change the active account — the container picks it up automatically on next start.

### Option 3 — Both accounts, choose at `docker run` time

Pass `ACCOUNT=enterprise` or `ACCOUNT=pro` as an environment variable:

```yaml
services:
  claude-enterprise:
    build: .
    environment:
      - CLAUDE_CONFIG_DIR=/claude-config
    volumes:
      - ${HOME}/.claude-switch/enterprise:/claude-config:ro
    profiles: [enterprise]
    stdin_open: true
    tty: true
    command: claude

  claude-pro:
    build: .
    environment:
      - CLAUDE_CONFIG_DIR=/claude-config
    volumes:
      - ${HOME}/.claude-switch/pro:/claude-config:ro
    profiles: [pro]
    stdin_open: true
    tty: true
    command: claude
```

```bash
docker compose --profile enterprise up   # use enterprise
docker compose --profile pro up          # use pro
```

### Minimal Dockerfile

Add these lines to any existing project Dockerfile:

```dockerfile
RUN npm install -g @anthropic-ai/claude-code
ENV CLAUDE_CONFIG_DIR=/claude-config
```

Then in `docker-compose.yml` add the volume mount — credentials stay on the host, never in the image.

### One-liner (no compose)

```bash
# Uses whichever account is active in claude-switch
ACTIVE=$(cat ~/.claude-switch/active 2>/dev/null || echo enterprise)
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
