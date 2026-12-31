# SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
#
# SPDX-License-Identifier: MIT

ARG \
    BASE_IMAGE

FROM ${BASE_IMAGE}

LABEL \
        org.opencontainers.image.title="Matrix Bridges" \
        org.opencontainers.image.description="Containerized bridges to interconnect services via Matrix" \
        org.opencontainers.image.url="https://hub.docker.com/r/nfrastack/matrix-bridges" \
        org.opencontainers.image.documentation="https://github.com/nfrastack/container-matrix-bridges/blob/main/README.md" \
        org.opencontainers.image.source="https://github.com/nfrastack/container-matrix-bridges.git" \
        org.opencontainers.image.authors="Nfrastack <code@nfrastack.com>" \
        org.opencontainers.image.vendor="Nfrastack <https://www.nfrastack.com>" \
        org.opencontainers.image.licenses="MIT"

ARG \
      DISCORD_VERSION="v0.7.8" \
      HOOKSHOT_VERSION="7.7.0" \
      META_VERSION="v0.2612.0" \
      SIGNAL_VERSION="v0.2612.0" \
      SLACK_VERSION="v0.2612.0" \
      TELEGRAM_VERSION="v0.2612.0" \
      WHATSAPP_VERSION="v0.2612.0" \
      DISCORD_REPO_URL="https://github.com/mautrix/discord" \
      HOOKSHOT_REPO_URL="https://github.com/matrix-org/matrix-hookshot" \
      META_REPO_URL="https://github.com/mautrix/meta" \
      SIGNAL_REPO_URL="https://github.com/mautrix/signal" \
      SLACK_REPO_URL="https://github.com/mautrix/slack" \
      TELEGRAM_REPO_URL="https://github.com/mautrix/telegram" \
      WHATSAPP_REPO_URL="https://github.com/mautrix/whatsapp" \
      GOLANG_VERSION \
      GIT_SHA

COPY CHANGELOG.md LICENSE README.md build-rules /usr/src/container/
COPY patches /usr/src/container/patches/

ENV \
    FFMPEG_BINARY=/usr/bin/ffmpeg \
    IMAGE_NAME="nfrastack/matrix-bridges" \
    IMAGE_REPO_URL="https://github.com/nfrastack/container-matrix-bridges/"

RUN echo "" && \
    set -a && \
    eval "$(nfx info)" && \
    BUILD_ENV=" \
                CONTAINER_ENABLE_SCHEDULING=TRUE \
                CONTAINER_ENABLE_LOGROTATE=TRUE \
              " && \
    MATRIXBRIDGES_BUILD_DEPS_ALPINE=" \
                                        build-base \
                                        git \
                                    " && \
    MATRIXBRIDGES_RUN_DEPS_ALPINE="  \
                                        postgresql-client \
                                        sqlite \
                                  "  && \
    DISCORD_BUILD_DEPS_ALPINE=" \
                                olm-dev \
                              " && \
    DISCORD_RUN_DEPS_ALPINE="  \
                                olm \
                                ffmpeg \
                            " && \
    HOOKSHOT_BUILD_DEPS_ALPINE=" \
                                    bash \
                                    cargo \
                                    cmake \
                                    curl \
                                    g++ \
                                    linux-headers \
                                    make \
                                    openssl-dev \
                                    pkgconf \
                                    python3 \
                                    rust \
                                    xz \
                               " && \
    HOOKSHOT_RUN_DEPS_ALPINE="  \
                                libstdc++ \
                                openssl \
                             "  && \
    META_BUILD_DEPS_ALPINE=" \
                               olm-dev \
                            " && \
    META_RUN_DEPS_ALPINE="  \
                            olm \
                            ffmpeg \
                         "  && \
    SIGNAL_BUILD_DEPS_ALPINE=" \
                                clang-dev \
                                cmake \
                                g++ \
                                git \
                                make \
                                musl-dev \
                                olm-dev \
                                protoc \
                                protobuf-dev \
                                rust \
                                zlib-dev \
                             " && \
    SIGNAL_RUN_DEPS_ALPINE="  \
                                olm \
                                ffmpeg \
                              " && \
    SLACK_BUILD_DEPS_ALPINE=" \
                                olm-dev \
                            " && \
    SLACK_RUN_DEPS_ALPINE=" \
                            olm \
                            ffmpeg \
                          " && \
    TELEGRAM_BUILD_DEPS_ALPINE=" \
                               " \
                               && \
    TELEGRAM_RUN_DEPS_ALPINE="  \
                                olm \
                                ffmpeg \
                             " && \
    WHATSAPP_BUILD_DEPS_ALPINE=" \
                                    olm-dev \
                                " && \
    WHATSAPP_RUN_DEPS_ALPINE="  \
                                olm \
                                ffmpeg \
                             " && \
    \
    nfx build log image && \
    nfx user add --uid 8008 --gid 8008 --group matrix --home /home/matrix --shell /sbin/nologin matrix && \
    mkdir -p /home/matrix && \
    chown matrix:matrix /home/matrix && \
    chown 700 /home/matrix && \
    mkdir -p /container/data/matrix-bridges && \
    \
    nfx package update && \
    nfx package upgrade && \
    nfx package install \
                    MATRIXBRIDGES_BUILD_DEPS \
                    MATRIXBRIDGES_RUN_DEPS \
                    && \
    nfx package build go ${GOLANG_VERSION} buildtime && \
    nfx package install \
                    HOOKSHOT_BUILD_DEPS \
                    HOOKSHOT_RUN_DEPS \
                    && \
    nfx package build node nodepkg && \
    cd /usr/src && \
    nfx build repo clone "${HOOKSHOT_REPO_URL}" "${HOOKSHOT_VERSION}" /usr/src/hookshot && \
    nfx package build pnpm "$(node -e 'const p=require("/usr/src/hookshot/package.json");const f=(p.devEngines&&p.devEngines.packageManager)||p.packageManager||"";const s=typeof f==="string"?f:f.name+"@"+f.version;process.stdout.write(s.replace(/^pnpm@/,"").replace(/[+].*$/,"").replace(/^v/,""))')" && \
    cd /usr/src/hookshot && \
    pnpm install --frozen-lockfile && \
    CARGO_NET_GIT_FETCH_WITH_CLI=true pnpm run build && \
    mkdir -p /opt/hookshot/bin/matrix-hookshot && \
    cp package.json pnpm-lock.yaml pnpm-workspace.yaml /opt/hookshot/bin/matrix-hookshot/ && \
    cd /opt/hookshot/bin/matrix-hookshot && \
    NODE_ENV=production pnpm install --frozen-lockfile && \
    cp -R /usr/src/hookshot/lib/. . && \
    cp -R /usr/src/hookshot/public public && \
    cp -R /usr/src/hookshot/assets assets && \
    chmod -R a+rX /opt/hookshot && \
    nfx build log add "Matrix Hookshot" "${HOOKSHOT_VERSION}" "${HOOKSHOT_REPO_URL}" && \
    nfx package install \
                    DISCORD_BUILD_DEPS \
                    DISCORD_RUN_DEPS \
                    && \
    cd /usr/src && \
    nfx build repo clone "${DISCORD_REPO_URL}" "${DISCORD_VERSION}" /usr/src/discord && \
    cd /usr/src/discord && \
    go build -o /usr/local/bin/mautrix-discord . && \
    mkdir -p /container/data/matrix-bridges/discord && \
    cp /usr/src/discord/example-config.yaml /container/data/matrix-bridges/discord/config.yaml.example && \
    chmod -R a+rX /container/data/matrix-bridges/discord && \
    nfx build log add "Mautrix Discord" "${DISCORD_VERSION}" "${DISCORD_REPO_URL}" && \
    \
    nfx package install \
                    META_BUILD_DEPS \
                    META_RUN_DEPS \
                    && \
    cd /usr/src && \
    nfx build repo clone "${META_REPO_URL}" "${META_VERSION}" /usr/src/meta && \
    cd /usr/src/meta && \
    go build -o /usr/local/bin/mautrix-meta ./cmd/mautrix-meta && \
    go build -o /usr/local/bin/mautrix-instagram ./cmd/mautrix-instagram && \
    mkdir -p /container/data/matrix-bridges/facebook /container/data/matrix-bridges/instagram && \
    /usr/local/bin/mautrix-meta -c /container/data/matrix-bridges/facebook/config.yaml.example -e && \
    /usr/local/bin/mautrix-instagram -c /container/data/matrix-bridges/instagram/config.yaml.example -e && \
    chmod -R a+rX /container/data/matrix-bridges/facebook /container/data/matrix-bridges/instagram && \
    nfx build log add "Mautrix Meta" "${META_VERSION}" "${META_REPO_URL}" && \
    \
    nfx package install \
                    SIGNAL_BUILD_DEPS \
                    SIGNAL_RUN_DEPS \
                    && \
    nfx package build rust "${RUST_VERSION}" buildtime && \
    export PATH="/root/.cargo/bin:${PATH}" && \
    cd /usr/src && \
    nfx build repo clone "${SIGNAL_REPO_URL}" "${SIGNAL_VERSION}" /usr/src/signal && \
    git -C /usr/src/signal apply /usr/src/container/patches/mautrix-signal-gallery.patch && \
    cd /usr/src/signal/pkg/libsignalgo/libsignal && \
    RUSTFLAGS="-Ctarget-feature=-crt-static" \
    RUSTC_WRAPPER="" \
    cargo build \
        -p libsignal-ffi \
        --profile=release \
        && \
    cd /usr/src/signal && \
    MAUTRIX_VERSION=$(cat go.mod | grep 'maunium.net/go/mautrix ' | awk '{ print $2 }') && \
    GO_LDFLAGS="-X main.Tag=$(git describe --exact-match --tags 2>/dev/null) -X main.Commit=$(git rev-parse HEAD) -X 'main.BuildTime=`date -Iseconds`' -X 'maunium.net/go/mautrix.GoModVersion=$MAUTRIX_VERSION'" && \
    LIBRARY_PATH=/usr/src/signal/pkg/libsignalgo/libsignal/target/release \
    go build -o /usr/local/bin/mautrix-signal ./cmd/mautrix-signal && \
    mkdir -p /container/data/matrix-bridges/signal && \
    /usr/local/bin/mautrix-signal -c /container/data/matrix-bridges/signal/config.yaml.example -e && \
    chmod -R a+rX /container/data/matrix-bridges/signal && \
    nfx build log add "Mautrix Signal" "${SIGNAL_VERSION}" "${SIGNAL_REPO_URL}" && \
    \
    nfx package install \
                    SLACK_BUILD_DEPS \
                    SLACK_RUN_DEPS \
                && \
    cd /usr/src && \
    nfx build repo clone "${SLACK_REPO_URL}" "${SLACK_VERSION}" /usr/src/slack && \
    cd /usr/src/slack && \
    go build -o /usr/local/bin/mautrix-slack ./cmd/mautrix-slack && \
    mkdir -p /container/data/matrix-bridges/slack && \
    /usr/local/bin/mautrix-slack -c /container/data/matrix-bridges/slack/config.yaml.example -e && \
    chmod -R a+rX /container/data/matrix-bridges/slack && \
    nfx build log add "Mautrix Slack" "${SLACK_VERSION}" "${SLACK_REPO_URL}" && \
    nfx package install \
                       TELEGRAM_BUILD_DEPS \
                       TELEGRAM_RUN_DEPS \
                    && \
    cd /usr/src && \
    nfx build repo clone "${TELEGRAM_REPO_URL}" "${TELEGRAM_VERSION}" /usr/src/telegram && \
    cd /usr/src/telegram && \
    go build -o /usr/local/bin/mautrix-telegram ./cmd/mautrix-telegram && \
    mkdir -p /container/data/matrix-bridges/telegram && \
    /usr/local/bin/mautrix-telegram -c /container/data/matrix-bridges/telegram/config.yaml.example -e && \
    chmod -R a+rX /container/data/matrix-bridges/telegram && \
    nfx build log add "Mautrix Telegram" "${TELEGRAM_VERSION}" "${TELEGRAM_REPO_URL}" && \
    \
    nfx package install \
                    WHATSAPP_BUILD_DEPS \
                    WHATSAPP_RUN_DEPS \
                    && \
    cd /usr/src && \
    nfx build repo clone "${WHATSAPP_REPO_URL}" "${WHATSAPP_VERSION}" /usr/src/whatsapp && \
    cd /usr/src/whatsapp && \
    MAUTRIX_VERSION=$(cat go.mod | grep 'maunium.net/go/mautrix ' | awk '{ print $2 }') && \
    GO_LDFLAGS="-s -w -X main.Tag=$(git describe --exact-match --tags 2>/dev/null) -X main.Commit=$(git rev-parse HEAD) -X 'main.BuildTime=`date -Iseconds`' -X 'maunium.net/go/mautrix.GoModVersion=$MAUTRIX_VERSION'" && \
    go build -ldflags="$GO_LDFLAGS" -o /usr/local/bin/mautrix-whatsapp ./cmd/mautrix-whatsapp && \
    mkdir -p /container/data/matrix-bridges/whatsapp && \
    /usr/local/bin/mautrix-whatsapp -c /container/data/matrix-bridges/whatsapp/config.yaml.example -e && \
    chmod -R a+rX /container/data/matrix-bridges/whatsapp && \
    nfx build log add "Mautrix WhatsApp" "${WHATSAPP_VERSION}" "${WHATSAPP_REPO_URL}" && \
    \
    chown matrix:matrix /container/data/matrix-bridges/ && \
    nfx package remove  \
                    MATRIXBRIDGES_BUILD_DEPS \
                    DISCORD_BUILD_DEPS \
                    HOOKSHOT_BUILD_DEPS \
                    META_BUILD_DEPS \
                    SIGNAL_BUILD_DEPS \
                    SLACK_BUILD_DEPS \
                    TELEGRAM_BUILD_DEPS \
                    WHATSAPP_BUILD_DEPS \
                    && \
    nfx package cleanup && \
    nfx build sbom snapshot && \
    rm -rf \
                /root/.cache \
                /root/.cargo \
                /root/.config \
                /root/.gitconfig \
                /root/.gradle \
                /root/go \
                /tmp/* \
                /usr/example-config.yaml \
                /usr/src/*

COPY rootfs /

