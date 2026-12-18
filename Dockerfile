# check=skip=InvalidDefaultArgInFrom
# All package/tool versions below are intentionally declared without defaults;
# real values are defined in VERSION and passed via Makefile / docker-compose.yaml's build.args.
ARG GO_VERSION
ARG GRAPHIFY_PYTHON_VERSION
ARG GRAPHIFY_VERSION
ARG NODE_MAJOR
ARG OPENTOFU_VERSION
ARG UV_VERSION

# ---------- Stage: Go (copy only the toolchain, no docs/tests) ----------
FROM golang:${GO_VERSION}-bookworm AS go
RUN rm -rf /usr/local/go/test /usr/local/go/doc /usr/local/go/api

# ---------- Stage: Node + npm packages (no cache) ----------
FROM node:${NODE_MAJOR}-bookworm-slim AS node
ARG OPENCODE_VERSION
ARG OPENSPEC_VERSION
RUN npm install -g --allow-scripts=@opencode/cli \
        @opencode/cli@${OPENCODE_VERSION} @fission-ai/openspec@${OPENSPEC_VERSION} \
    && npm cache clean --force \
    && rm -rf /root/.npm /tmp/*

# ---------- Stage: downloaded binaries (kubectl, helm, yq, code-server) ----------
FROM ubuntu:24.04 AS tools
ARG TARGETARCH
ARG CODESERVER_VERSION
ARG HELM_VERSION
ARG KUBECTL_VERSION
ARG YQ_VERSION
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl wget \
    && rm -rf /var/lib/apt/lists/*

RUN cd /tmp \
    && curl -fsSL -O "https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${TARGETARCH}/kubectl" \
    && curl -fsSL -O "https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${TARGETARCH}/kubectl.sha256" \
    && echo "$(cat kubectl.sha256)  kubectl" | sha256sum -c - \
    && install -m 0755 kubectl /out-kubectl

RUN cd /tmp \
    && curl -fsSL -O "https://get.helm.sh/helm-v${HELM_VERSION}-linux-${TARGETARCH}.tar.gz" \
    && curl -fsSL -O "https://get.helm.sh/helm-v${HELM_VERSION}-linux-${TARGETARCH}.tar.gz.sha256sum" \
    && sha256sum -c "helm-v${HELM_VERSION}-linux-${TARGETARCH}.tar.gz.sha256sum" \
    && tar -xzf "helm-v${HELM_VERSION}-linux-${TARGETARCH}.tar.gz" \
    && install -m 0755 "linux-${TARGETARCH}/helm" /out-helm

# yq's `checksums` file lists multiple hashes per artifact; field 19 is the SHA-256.
RUN cd /tmp \
    && wget -q "https://github.com/mikefarah/yq/releases/download/v${YQ_VERSION}/yq_linux_${TARGETARCH}" -O yq \
    && wget -q "https://github.com/mikefarah/yq/releases/download/v${YQ_VERSION}/checksums" -O checksums \
    && EXPECTED=$(awk -v f="yq_linux_${TARGETARCH}" '$1 == f { print $19 }' checksums) \
    && printf '%s' "$EXPECTED" | grep -Eq '^[0-9a-f]{64}$' \
    && echo "${EXPECTED}  yq" | sha256sum -c - \
    && install -m 0755 yq /out-yq

# code-server publishes no checksum file, so only the version is pinned (in
# VERSION). The archive's top-level directory is
# `code-server-${CODESERVER_VERSION}-linux-${TARGETARCH}`.
RUN cd /tmp \
    && TARBALL="code-server-${CODESERVER_VERSION}-linux-${TARGETARCH}.tar.gz" \
    && curl -fsSL -o "${TARBALL}" "https://github.com/coder/code-server/releases/download/v${CODESERVER_VERSION}/${TARBALL}" \
    && mkdir -p /out-code-server \
    && tar -xzf "${TARBALL}" -C /out-code-server --strip-components=1

# ---------- Official images for static binaries ----------
FROM ghcr.io/opentofu/opentofu:${OPENTOFU_VERSION}-minimal AS tofu
FROM ghcr.io/astral-sh/uv:${UV_VERSION} AS uv

# ---------- Final image ----------
FROM ubuntu:26.04

ARG PYTHON_VERSION
ARG OPENCODE_VERSION
ARG GO_VERSION
ARG GRAPHIFY_PYTHON_VERSION
ARG GRAPHIFY_VERSION

LABEL org.opencontainers.image.title="opencode-devbox" \
      org.opencontainers.image.description="Dev environment: go, opentofu, node.js, python, opencode, openspec, graphify, code-server, kubectl, helm, make, glab" \
      org.opencontainers.image.version="${OPENCODE_VERSION}"

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=UTC \
    HOME=/home/agent \
    BASH_ENV=/etc/sandbox-persistent.sh \
    GO_VERSION=${GO_VERSION} \
    OPENCODE_VERSION=${OPENCODE_VERSION} \
    OPENCODE_CONFIG=/home/agent/.config/opencode/opencode.jsonc \
    OPENCODE_SERVER_PASSWORD=opencode \
    GOPATH=/home/agent/go \
    GRAPHIFY_OUT=docs/graphify \
    UV_PYTHON_INSTALL_DIR=/opt/python \
    UV_LINK_MODE=copy \
    PATH=/usr/local/go/bin:/home/agent/go/bin:${PATH}

# Essential packages only (no software-properties-common, gnupg, python-dev, etc.)
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    fd-find \
    git \
    glab \
    jq \
    less \
    libatomic1 \
    make \
    ripgrep \
    tree \
    unzip \
    vim-tiny \
    zip \
    && rm -rf /var/lib/apt/lists/* /var/cache/apt/* \
    && (userdel -r ubuntu 2>/dev/null || true) \
    && (groupdel ubuntu 2>/dev/null || true) \
    && groupadd -g 1000 agent \
    && useradd -u 1000 -g 1000 -m -d /home/agent -s /bin/bash agent \
    && touch /etc/sandbox-persistent.sh \
    && chown agent:agent /etc/sandbox-persistent.sh \
    && chmod 0644 /etc/sandbox-persistent.sh

# Binaries copied from the other stages
COPY --from=tools /out-kubectl /usr/local/bin/kubectl
COPY --from=tools /out-helm    /usr/local/bin/helm
COPY --from=tools /out-yq      /usr/local/bin/yq
COPY --from=tools /out-code-server /opt/code-server
# code-server's launcher resolves symlinks, so a link in /usr/local/bin works.
RUN ln -s /opt/code-server/bin/code-server /usr/local/bin/code-server
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 0755 /usr/local/bin/entrypoint.sh
COPY --from=tofu  /usr/local/bin/tofu /usr/local/bin/tofu
COPY --from=uv    /uv /usr/local/bin/uv
COPY --from=go    /usr/local/go /usr/local/go

# Node (binary + global modules) without apt/nodesource
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
    && ln -s ../lib/node_modules/@opencode/cli/bin/opencode.exe /usr/local/bin/opencode \
    && ln -s ../lib/node_modules/@fission-ai/openspec/bin/openspec.js /usr/local/bin/openspec

# Standalone Python via uv (no deadsnakes PPA, no -dev packages, no get-pip)
RUN uv python install ${PYTHON_VERSION} \
    && PY="$(uv python find ${PYTHON_VERSION})" \
    && ln -s "$PY" /usr/local/bin/python3 \
    && ln -s "$PY" /usr/local/bin/python \
    && rm -rf /root/.cache ${HOME}/.cache

# Graphify (knowledge-graph CLI) requires Python 3.11.5-3.14, so install it
# in a dedicated uv tool env on its own managed Python instead of the system
# Python. The `graphify` executable is linked into /usr/local/bin.
RUN uv python install ${GRAPHIFY_PYTHON_VERSION} \
    && UV_TOOL_DIR=/opt/uv-tools UV_TOOL_BIN_DIR=/usr/local/bin \
       uv tool install --no-cache --python ${GRAPHIFY_PYTHON_VERSION} \
           "graphifyy==${GRAPHIFY_VERSION}" \
    && rm -rf /root/.cache ${HOME}/.cache

# List every intermediate directory explicitly: `install -d` only applies
# -o/-g to the directories named as arguments, not to implicitly created
# parents such as ${HOME}/.config or ${HOME}/.local.
RUN install -d -o agent -g agent \
        /workspace \
        ${GOPATH} ${GOPATH}/src ${GOPATH}/bin \
        ${HOME}/.cache \
        ${HOME}/.config ${HOME}/.config/opencode \
        ${HOME}/.local ${HOME}/.local/share ${HOME}/.local/share/opencode \
        ${HOME}/.local/state ${HOME}/.local/state/opencode \
        ${HOME}/.code-server ${HOME}/.code-server/config ${HOME}/.code-server/share

USER agent
WORKDIR /workspace
EXPOSE 4096 8080

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]