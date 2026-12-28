#!/bin/bash
# Build-time fetch of the official Bedrock Dedicated Server (BDS).
# Fails the build if no source yields a valid zip, so a broken image is never produced.
set -euo pipefail

BEDROCK_VERSION=${BEDROCK_VERSION:-1.21.40.01}
SERVER_DIR="/bedrock/server"
TMP_DIR=$(mktemp -d)
ZIP="${TMP_DIR}/bedrock-server.zip"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "=== Bedrock Dedicated Server download ==="
echo "Version: ${BEDROCK_VERSION}"

# Current official location first; older CDN host kept as fallback.
DOWNLOAD_URLS=(
    "https://www.minecraft.net/bedrockdedicatedserver/bin-linux/bedrock-server-${BEDROCK_VERSION}.zip"
    "https://minecraft.azureedge.net/bin-linux/bedrock-server-${BEDROCK_VERSION}.zip"
)

for url in "${DOWNLOAD_URLS[@]}"; do
    echo "Trying: ${url}"
    if curl -fsSL --connect-timeout 15 --max-time 300 "$url" -o "$ZIP" && unzip -tq "$ZIP" >/dev/null 2>&1; then
        echo "Downloaded valid archive from: ${url}"
        break
    fi
    echo "  not usable, trying next source"
    rm -f "$ZIP"
done

if [ ! -f "$ZIP" ]; then
    echo "ERROR: could not download Bedrock server ${BEDROCK_VERSION} from any source" >&2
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
