FROM ubuntu:25.10

ENV DEBIAN_FRONTEND=noninteractive

# ---- Base system + essential tools ----
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git sudo bash-completion \
    unzip zip xz-utils \
    ripgrep fd-find jq less vim nano \
    build-essential pkg-config \
    software-properties-common \
    && rm -rf /var/lib/apt/lists/*

# Make fd available as `fd`
RUN ln -s $(which fdfind) /usr/local/bin/fd || true

# ---- Install Node.js (LTS) ----
RUN curl -fsSL https://deb.nodesource.com/setup_lts.x | bash - \
    && apt-get install -y nodejs \
    && npm install -g npm@latest

# ---- Python tooling ----
RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip pipx \
    && rm -rf /var/lib/apt/lists/*

COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /usr/local/bin/

# ---- Java tooling ----
RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-21-jdk-headless maven \
    && rm -rf /var/lib/apt/lists/*

# ---- Copilot CLI ----
RUN npm install -g @github/copilot

# ---- Claude CLI ----
RUN npm install -g @anthropic-ai/claude-code

# ---- Playwright system dependencies ----
RUN apt-get update && apt-get install -y --no-install-recommends \
    libglib2.0-0 libnss3 libnspr4 libdbus-1-3 \
    libatk1.0-0 libatk-bridge2.0-0 libcups2 \
    libdrm2 libxkbcommon0 libxcomposite1 \
    libxdamage1 libxfixes3 libxrandr2 \
    libgbm1 libasound2t64 \
    libpango-1.0-0 libcairo2 \
    fonts-liberation fonts-noto-color-emoji \
    && rm -rf /var/lib/apt/lists/*

# ---- Install LaTeX and ffmpeg for manim ----
RUN apt-get update && apt-get install -y --no-install-recommends \
    texlive-latex-recommended texlive-latex-extra ffmpeg dvisvgm libcairo2-dev libpango1.0-dev \
    && rm -rf /var/lib/apt/lists/*

# ---- Preinstall Playwright browsers ----
# ---- Playwright browsers ----
ENV PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS=true
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/ms-playwright


RUN npm install -g playwright \
    && npx playwright install \
    && chmod -R a+rX /opt/ms-playwright \
    && rm -rf /root/.npm

# ---- Opencode CLI ----
RUN npm install -g opencode-ai

# ---- Default user (overridden by podman keep-id) ----
RUN useradd -ms /bin/bash appuser
USER appuser

# ---- Environment tweaks ----
#ENV PIPX_BIN_DIR=/usr/local/bin
#ENV PIPX_HOME=/opt/pipx
#ENV PATH="/usr/local/bin:$PATH"

WORKDIR /project
CMD ["/bin/bash"]
