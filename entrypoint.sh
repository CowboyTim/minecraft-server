#!/bin/bash
set -e

SERVER_PORT=${SERVER_PORT:-25565}
MAX_MEMORY=${MAX_MEMORY:-1G}
MIN_MEMORY=${MIN_MEMORY:-512M}
LEVEL_NAME=${LEVEL_NAME:-world}
MODE=${MODE:-survival}
DIFFICULTY=${DIFFICULTY:-normal}
MAX_PLAYERS=${MAX_PLAYERS:-20}
VIEW_DISTANCE=${VIEW_DISTANCE:-10}
PVP=${PVP:-true}
ALLOW_FLIGHT=${ALLOW_FLIGHT:-false}
ENABLE_COMMAND_BLOCK=${ENABLE_COMMAND_BLOCK:-false}
OP_PLAYER=${OP_PLAYER:-}

SERVER_JAR="/minecraft/server/minecraft-server.jar"

if [ ! -f "$SERVER_JAR" ]; then
    echo "ERROR: Minecraft server jar not found at $SERVER_JAR" 
    echo "This should have been downloaded at build time."  
    exit 1
fi

echo "Starting Minecraft server..."
echo "Using server jar: ${SERVER_JAR}"

exec java \
    -Xms${MIN_MEMORY} \
    -Xmx${MAX_MEMORY} \
    -XX:+UseG1GC \
    -XX:+ParallelRefProcEnabled \
    -XX:MaxGCPauseMillis=200 \
    -XX:+UnlockExperimentalVMOptions \
    -XX:+DisableExplicitGC \
    -XX:+AlwaysPreTouch \
    -XX:G1NewSizePercent=30 \
    -XX:G1MaxNewSizePercent=40 \
    -XX:G1HeapRegionSize=8M \
    -XX:G1ReservePercent=15 \
    -XX:G1MixedGCLiveThresholdPercent=90 \
    -Djava.net.preferIPv4Stack=true \
    -Djava.net.preferIPv6Addresses=true \
    -jar "${SERVER_JAR}" \
    nogui \
    -port "${SERVER_PORT}" \
    -eula true \
    -level-name "${LEVEL_NAME}" \
    -mode "${MODE}" \
    -difficulty "${DIFFICULTY}" \
    -max-players "${MAX_PLAYERS}" \
    -view-distance "${VIEW_DISTANCE}" \
    -pvp "${PVP}" \
    -allow-flight "${ALLOW_FLIGHT}" \
    -enable-command-block "${ENABLE_COMMAND_BLOCK}"

