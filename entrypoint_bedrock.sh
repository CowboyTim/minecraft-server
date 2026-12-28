#!/bin/bash
# Bedrock container entrypoint.
# - The server binary is baked into the image (see download_bedrock.sh); nothing is downloaded here.
# - Persistent state: worlds in /bedrock/world, config files in /bedrock/config.
# - server.properties is regenerated from env vars on every start, so env changes take effect.
set -euo pipefail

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
CONFIG_DIR="/bedrock/config"

echo "=== Starting Bedrock Dedicated Server ==="
echo "Port: ${SERVER_PORT} (UDP, IPv4 + IPv6)"
echo "World: ${LEVEL_NAME}"

if [ ! -x "$BEDROCK_DIR/bedrock_server" ]; then
    echo "ERROR: $BEDROCK_DIR/bedrock_server not found; the image was built without the server." >&2
    exit 1
fi

# Config files live in the config volume; symlink them into the server directory.
for f in allowlist.json permissions.json; do
    [ -f "$CONFIG_DIR/$f" ] || echo "[]" > "$CONFIG_DIR/$f"
    ln -sfn "$CONFIG_DIR/$f" "$BEDROCK_DIR/$f"
done

cat > "$CONFIG_DIR/server.properties" << PROPS
server-name=${SERVER_NAME}
gamemode=${GAMEMODE}
difficulty=${DIFFICULTY}
max-players=${MAX_PLAYERS}
server-port=${SERVER_PORT}
server-portv6=${SERVER_PORT}
level-name=${LEVEL_NAME}
online-mode=${ONLINE_MODE}
white-list=${WHITELIST}
pvp=${PVP}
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
ln -sfn "$CONFIG_DIR/server.properties" "$BEDROCK_DIR/server.properties"

# BDS stores worlds under ./worlds relative to its directory; point that at the world volume.
mkdir -p "$WORLD_DIR"
if [ ! -L "$BEDROCK_DIR/worlds" ]; then
    rm -rf "$BEDROCK_DIR/worlds"
    ln -s "$WORLD_DIR" "$BEDROCK_DIR/worlds"
fi

# BDS loads its bundled shared libraries from the current directory.
cd "$BEDROCK_DIR"
export LD_LIBRARY_PATH=.
exec ./bedrock_server
