# MINECRAFT SERVER
FROM alpine AS mc-server

RUN apk add --no-cache \
        openjdk21 bash curl wget iproute2 python3

ARG MINECRAFT_VERSION=1.21.4

RUN mkdir -p /minecraft/server && mkdir -p /minecraft/world

# Copy download script (handles fetching server jar from Mojang at build time)
COPY --chmod=0555 --chown=root download_server.sh /
ENV MINECRAFT_VERSION=${MINECRAFT_VERSION}
RUN /download_server.sh

# Copy entrypoint script (runs the pre-downloaded server)  
COPY --chmod=0555 --chown=root entrypoint.sh /

ENTRYPOINT ["/entrypoint.sh"]

