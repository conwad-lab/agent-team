# The container Codex and the gates run in on the host Mac when CODEX_CONTAINER=1 (team/CODEX-CLI.md § Container, [K12]).
# Built by `bin/codex-cli-install --container`, which writes the image id into ~/.config/agent-team/codex-cli.env.
# One image for every team repo: add a toolchain by editing this file and running that line again.
# Deliberately absent: gh, sudo, ssh keys, any token. The poller mounts the tree at /work and nothing else of the host.
FROM node:22-bookworm-slim

ARG GO_VERSION=1.27.5
ARG CODEX_VERSION=latest
# 1 = also install agy (Antigravity CLI) for the `agy` provider; `bin/codex-cli-install --agy` builds with it (§ Providers, agy)
ARG AGY=0

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash ca-certificates curl git jq make unzip xz-utils \
      python3 python3-pip python3-venv \
      chromium fonts-liberation \
      tinyproxy \
 && rm -rf /var/lib/apt/lists/*

# Go from go.dev for the machine's own architecture (the mini is arm64); go.mod may ask for a newer toolchain, which
# `go` then fetches itself (GOTOOLCHAIN=auto, network on)
RUN arch="$(dpkg --print-architecture)" \
 && curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-${arch}.tar.gz" | tar -xz -C /usr/local

RUN npm install -g "@openai/codex@${CODEX_VERSION}" && npm cache clean --force

# the node image's uid 1000 becomes `codex`; the poller runs the container as 1000:1000 with every capability dropped
RUN usermod -l codex -d /home/codex -m node && groupmod -n codex node \
 && mkdir -p /home/codex/.codex /work && chown -R codex:codex /home/codex /work

ENV HOME=/home/codex \
    PATH=/usr/local/go/bin:/home/codex/go/bin:/home/codex/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    CHROME_BIN=/usr/bin/chromium \
    PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium \
    PUPPETEER_SKIP_DOWNLOAD=1 \
    CHROMIUM_FLAGS=--no-sandbox \
    PIP_BREAK_SYSTEM_PACKAGES=1 \
    CI=1

USER codex
# agy from Google's own installer, as the container's user, into ~/.local/bin (on PATH above). Its sign-in is not in the
# image: the poller mounts a copy of the one `agy login` made in this container (AGY_HOME) at ~/.gemini for each run.
RUN mkdir -p /home/codex/.gemini \
 && if [ "$AGY" = 1 ]; then curl -fsSL https://antigravity.google/cli/install.sh | bash && test -x /home/codex/.local/bin/agy; fi
WORKDIR /work
