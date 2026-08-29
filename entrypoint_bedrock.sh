#!/bin/bash
set -e

SERVER_PORT=${SERVER_PORT:-19132}
SERVER_NAME=${SERVER_NAME:-Bedrock Server}
GAMEMODE=${GAMEMODE:-survival}
DIFFICULTY=${DIFFICULTY:-normal}
MAX_PLAYERS=${MAX_PLAYERS:-20}
LEVEL_NAME=${LEVEL_NAME:-world}
ONLINE_MODE=${ONLINE_MODE:-true}
WHITELIST=${WHITELIST:-false}
PVP=${PVP:-true}

BEDROCK_DIR="/bedrock/server"
WORLD_DIR="/bedrock/world"

echo "=== Starting Bedrock Dedicated Server ==="
echo "Port: $SERVER_PORT (UDP)"
echo "World: $LEVEL_NAME"

# Download Bedrock server if not present (first run or build-time download failed)
if [ ! -f "$BEDROCK_DIR/bedrock_server" ] || [ -f "$BEDROCK_DIR/bedrock_server.missing" ]; then
    echo "Bedrock server binary not found, downloading at startup..."
    rm -f "$BEDROCK_DIR/bedrock_server.missing"
    
    BEDROCK_VERSION=${BEDROCK_VERSION:-1.21.40.01}
    DOWNLOAD_URLS=(
        "https://minecraft.azureedge.net/bin-linux/bedrock-server-${BEDROCK_VERSION}.zip"
        "https://minecraft.net/download/server/bedrock/${BEDROCK_VERSION}/bedrock-server.zip"
    )
    
    DOWNLOAD_SUCCESS=false
    for DOWNLOAD_URL in "${DOWNLOAD_URLS[@]}"; do
        echo "Trying: $DOWNLOAD_URL"
        if curl -sL --fail --connect-timeout 10 --max-time 120 "$DOWNLOAD_URL" -o "/tmp/bedrock-server.zip" 2>/dev/null; then
            if file "/tmp/bedrock-server.zip" | grep -q "Zip archive"; then
                DOWNLOAD_SUCCESS=true
                echo "Downloaded successfully from: $DOWNLOAD_URL"
                break
            fi
        fi
        echo "Failed, trying next..."
    done
    
    if [ "$DOWNLOAD_SUCCESS" = false ]; then
        echo "ERROR: Could not download Bedrock server from any source"
        echo "Please check network connectivity to minecraft.azureedge.net"
        exit 1
    fi
    
    echo "Extracting..."
    mkdir -p "$BEDROCK_DIR"
    unzip -q -o "/tmp/bedrock-server.zip" -d "$BEDROCK_DIR" || {
        echo "ERROR: Failed to extract Bedrock server zip"
        exit 1
    }
    chmod +x "$BEDROCK_DIR/bedrock_server"
    echo "Download and extraction complete!"
fi

# Generate server.properties if not exists
if [ ! -f "$BEDROCK_DIR/server.properties" ]; then
    echo "Generating server.properties..."
    cat > "$BEDROCK_DIR/server.properties" << PROPS
server-name=$SERVER_NAME
gamemode=$GAMEMODE
difficulty=$DIFFICULTY
max-players=$MAX_PLAYERS
server-port=$SERVER_PORT
server-portv6=$SERVER_PORT
level-name=$LEVEL_NAME
online-mode=$ONLINE_MODE
white-list=$WHITELIST
pvp=$PVP
enable-cheats=false
tick-distance=4
view-distance=32
player-idle-timeout=30
max-threads=8
level-seed=
default-player-permission-level=member
texturepack-required=false
content-log-file-enabled=false
compression-threshold=1
server-authoritative-movement=server-auth
player-movement-score-threshold=20
player-movement-distance-threshold=0.3
player-movement-duration-threshold-in-ms=500
correct-player-movement=false
PROPS
fi

# Ensure world directory exists
mkdir -p "$WORLD_DIR/$LEVEL_NAME"

# Run the server
cd "$BEDROCK_DIR"
exec ./bedrock_server

