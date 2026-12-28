#!/bin/bash
# Build-time fetch of the official Bedrock Dedicated Server (BDS).
# Fails the build if the server cannot be fetched, so a broken image is never produced.
set -euo pipefail

BEDROCK_VERSION=${BEDROCK_VERSION:-1.21.40.01}
SERVER_DIR="/bedrock/server"
TMP_DIR=$(mktemp -d)
ZIP="${TMP_DIR}/bedrock-server.zip"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "=== Bedrock Dedicated Server download ==="
echo "Version: ${BEDROCK_VERSION}"

# Official Mojang location. minecraft.net has reset HTTP/2 connections from some clients,
# so force HTTP/1.1, send a browser-like User-Agent, and retry a few times.
URL="https://www.minecraft.net/bedrockdedicatedserver/bin-linux/bedrock-server-${BEDROCK_VERSION}.zip"
UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36"

echo "Downloading: ${URL}"
DOWNLOADED=false
for attempt in 1 2 3; do
    if curl -fsSL --http1.1 -A "$UA" --retry 2 --retry-delay 5 --connect-timeout 15 --max-time 300 "$URL" -o "$ZIP" \
        && unzip -tq "$ZIP" >/dev/null 2>&1; then
        DOWNLOADED=true
        break
    fi
    echo "  attempt ${attempt} failed, retrying"
    rm -f "$ZIP"
    sleep 10
done

if [ "$DOWNLOADED" != true ]; then
    echo "ERROR: could not download Bedrock server ${BEDROCK_VERSION} from ${URL}" >&2
    exit 1
fi

mkdir -p "$SERVER_DIR"
unzip -q -o "$ZIP" -d "$SERVER_DIR"
chmod +x "$SERVER_DIR/bedrock_server"

if [ ! -x "$SERVER_DIR/bedrock_server" ]; then
    echo "ERROR: bedrock_server binary missing after extraction" >&2
    exit 1
fi

echo "Download successful: $(du -h "$SERVER_DIR/bedrock_server" | cut -f1) binary at $SERVER_DIR/bedrock_server"
