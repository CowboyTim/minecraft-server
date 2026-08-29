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
FROM alpine AS bedrock-server-base

RUN apk add --no-cache \
        bash curl wget iproute2 libstdc++ libgcc

ARG BEDROCK_VERSION=1.21.40.01

RUN mkdir -p /bedrock/server && mkdir -p /bedrock/world

COPY --chmod=0555 --chown=root download_bedrock.sh /
ENV BEDROCK_VERSION=${BEDROCK_VERSION}
RUN /download_bedrock.sh

COPY --chmod=0555 --chown=root entrypoint_bedrock.sh /
ENTRYPOINT ["/entrypoint_bedrock.sh"]

