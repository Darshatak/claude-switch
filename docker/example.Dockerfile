# ─────────────────────────────────────────────────────────────────────────────
# Example: Add Claude CLI to YOUR existing project's Dockerfile
# Just copy the relevant sections into your own Dockerfile
# ─────────────────────────────────────────────────────────────────────────────

FROM node:22-slim

# ── 1. Install Claude CLI ──────────────────────────────────────────────────
RUN npm install -g @anthropic-ai/claude-code

# ── 2. Tell Claude where to find credentials (mounted at runtime) ──────────
ENV CLAUDE_CONFIG_DIR=/claude-config

# ── 3. Your normal project setup ──────────────────────────────────────────
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .

# ── 4. Example: use Claude in a script ────────────────────────────────────
# RUN claude -p "review this code" --output-format json > review.json
# This works at build time if you pass credentials via BuildKit secret:
# docker build --secret id=claude_config,src=$HOME/.claude-switch/enterprise .
# Then in Dockerfile: RUN --mount=type=secret,id=claude_config,target=/claude-config claude ...

# ── 5. At runtime, mount credentials ──────────────────────────────────────
# docker run -v ~/.claude-switch/enterprise:/claude-config:ro your-image

EXPOSE 3000
CMD ["node", "server.js"]

# ─────────────────────────────────────────────────────────────────────────────
# Quickstart for your docker-compose.yml:
#
# services:
#   app:
#     build: .
#     environment:
#       - CLAUDE_CONFIG_DIR=/claude-config
#     volumes:
#       - ${HOME}/.claude-switch/enterprise:/claude-config:ro
# ─────────────────────────────────────────────────────────────────────────────
