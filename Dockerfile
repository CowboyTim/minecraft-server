# MINECRAFT SERVER
FROM alpine AS mc-server

RUN apk add --no-cache \
        openjdk21 bash curl wget iproute2

ARG MINECRAFT_VERSION=1.21.4

RUN mkdir -p /minecraft/server && mkdir -p /minecraft/world

# Download Minecraft server jar at build time using official endpoints with fallback
RUN set -e; \
    JAR_URL=""; \
    echo "Downloading Minecraft $MINECRAFT_SERVER_JAR..."; \
    for url in \
      "https://piston-data.mojang.com/v1/objects/${MINECRAFT_SERVER_JAR}/server.jar" \
      "https://launcher.mojang.com/v1/objects/${MINECRAFT_SERVER_JAR}/server.jar" \
      "https://mirror.kku.ac.th/Mirror/piston-data.mojang.com/v1/objects/${MINECRAFT_SERVER_JAR}/server.jar" \
    ; do \
      if curl -sL "$url" -o "/minecraft/server/minecraft-server.jar" 2>/dev/null && [ -s "/minecraft/server/minecraft-server.jar" ]; then \
        echo "Downloaded successfully from: $url"; \
        break; \
      fi; \
      echo "Failed, trying next mirror..."; \
    done; \
    if [ ! -s "/minecraft/server/minecraft-server.jar" ]; then \
      echo "ERROR: Failed to download Minecraft ${MINECRAFT_VERSION} server jar from all sources."; \
      exit 1; \
    fi

# Copy entrypoint script (runs the pre-downloaded server)
COPY --chmod=0555 --chown=root entrypoint.sh /

ENTRYPOINT ["/entrypoint.sh"]

