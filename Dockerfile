# Agent environment for compliance-tracker (Next.js 16 / React 19 / TypeScript).
# Adapted from the LaunchCode Agentic Engineer module_1 course Dockerfile.
# No secrets or credentials are baked in: DATABASE_URL is intentionally unset,
# so the app uses its in-memory fallback store.

# Next.js 16 requires Node >= 20.9; match the host's Node 24.
FROM node:24-slim

WORKDIR /workspace

# General course tooling (Node/npm come from the base image).
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    git \
    bash \
    ca-certificates \
    nano \
    procps \
    && rm -rf /var/lib/apt/lists/*

ENV NEXT_TELEMETRY_DISABLED=1

# Install Claude Code, plus tsx so scripts/test-phase2.mjs can resolve the
# project's TypeScript files and "@/..." path aliases.
RUN npm install -g @anthropic-ai/claude-code tsx

# Project dependencies, installed from the lockfile. Run the container with a
# named volume on /workspace/node_modules so the bind-mounted source does not
# hide these Linux-native packages (SWC, Tailwind oxide).
COPY package.json package-lock.json ./
RUN npm ci

# Claude Code configuration: default settings + status line
RUN mkdir -p /root/.claude
COPY docker/settings.json /root/.claude/settings.json
COPY docker/statusline.sh /root/.claude/statusline.sh
RUN sed -i 's/\r$//' /root/.claude/statusline.sh && \
    chmod +x /root/.claude/statusline.sh

# Copy entrypoint script (persists Claude login via the claude-auth volume)
COPY docker/docker-entrypoint.sh /usr/local/bin/
RUN sed -i 's/\r$//' /usr/local/bin/docker-entrypoint.sh && \
    chmod +x /usr/local/bin/docker-entrypoint.sh

# Shell quality-of-life improvements
RUN echo 'export PS1="compliance-tracker:\\w# "' >> /root/.bashrc && \
    echo 'alias ll="ls -alF"' >> /root/.bashrc && \
    echo 'alias la="ls -A"' >> /root/.bashrc && \
    echo 'alias l="ls -CF"' >> /root/.bashrc

# Next.js dev server
EXPOSE 3000

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["/bin/bash"]
