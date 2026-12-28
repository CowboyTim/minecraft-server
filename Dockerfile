# ============================================================================
# JAVA EDITION SERVER (mc-server target)
# ============================================================================
FROM alpine AS mc-server-base

RUN apk add --no-cache \
        openjdk21 bash curl wget iproute2 python3

ARG MINECRAFT_VERSION=1.21.4

RUN mkdir -p /minecraft/server && mkdir -p /minecraft/world

COPY --chmod=0555 --chown=root download_server.sh /
ENV MINECRAFT_VERSION=${MINECRAFT_VERSION}
RUN /download_server.sh

COPY --chmod=0555 --chown=root entrypoint.sh /
ENTRYPOINT ["/entrypoint.sh"]


# ============================================================================
# BEDROCK EDITION SERVER (bedrock-server target)
# ============================================================================
# BDS is linked against glibc, so this stage uses Debian rather than Alpine (musl).
FROM debian:bookworm-slim AS bedrock-server-base

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates curl unzip libcurl4 \
    && rm -rf /var/lib/apt/lists/*

# Unprivileged runtime user; the server never runs as root.
RUN groupadd --system --gid 1000 bedrock \
    && useradd --system --uid 1000 --gid bedrock --home-dir /bedrock --shell /usr/sbin/nologin bedrock

ARG BEDROCK_VERSION=1.21.40.01

RUN mkdir -p /bedrock/server /bedrock/world /bedrock/config \
    && chown -R bedrock:bedrock /bedrock

# Build-time download: fails the build if the server cannot be fetched.
COPY --chmod=0555 --chown=root download_bedrock.sh /
ENV BEDROCK_VERSION=${BEDROCK_VERSION}
RUN /download_bedrock.sh && chown -R bedrock:bedrock /bedrock/server

COPY --chmod=0555 --chown=root entrypoint_bedrock.sh /

USER bedrock
WORKDIR /bedrock/server
EXPOSE 19132/udp
ENTRYPOINT ["/entrypoint_bedrock.sh"]

