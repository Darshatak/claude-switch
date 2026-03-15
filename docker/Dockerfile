# Claude-enabled Docker container
# Credentials are NEVER baked into the image — mounted at runtime via volume

FROM node:22-slim

# Install Claude CLI globally
RUN npm install -g @anthropic-ai/claude-code

# Set config dir — will be mounted from host at runtime
ENV CLAUDE_CONFIG_DIR=/claude-config

WORKDIR /app

# Copy your project files
COPY . .

# Install project dependencies (if any)
RUN npm install --omit=dev 2>/dev/null || true

CMD ["claude", "--version"]
