#!/bin/bash
set -e

BEDROCK_VERSION=${BEDROCK_VERSION:-1.21.40.01}
SERVER_DIR="/bedrock/server"

echo "=== Bedrock Dedicated Server Download ==="
echo "Version: $BEDROCK_VERSION"

# Try multiple URL patterns for Bedrock server download
DOWNLOAD_URLS=(
    "https://minecraft.azureedge.net/bin-linux/bedrock-server-${BEDROCK_VERSION}.zip"
    "https://minecraft.net/download/server/bedrock/${BEDROCK_VERSION}/bedrock-server.zip"
)

DOWNLOAD_SUCCESS=false
for DOWNLOAD_URL in "${DOWNLOAD_URLS[@]}"; do
    echo "Trying: $DOWNLOAD_URL"
    if curl -sL --fail --connect-timeout 10 --max-time 60 "$DOWNLOAD_URL" -o "/tmp/bedrock-server.zip" 2>/dev/null; then
        if file "/tmp/bedrock-server.zip" | grep -q "Zip archive"; then
            DOWNLOAD_SUCCESS=true
            echo "Downloaded successfully from: $DOWNLOAD_URL"
            break
        else
            echo "Downloaded file is not a valid zip, trying next..."
        fi
    else
        echo "Failed, trying next..."
    fi
done

if [ "$DOWNLOAD_SUCCESS" = false ]; then
    echo "WARNING: Could not download Bedrock server at build time"
    echo "The server binary will need to be downloaded at container startup"
    echo "Create empty placeholder to allow build to succeed"
    mkdir -p "$SERVER_DIR"
    touch "$SERVER_DIR/bedrock_server.missing"
    exit 0
fi

echo "Extracting..."
mkdir -p "$SERVER_DIR"
unzip -q -o "/tmp/bedrock-server.zip" -d "$SERVER_DIR" || {
    echo "ERROR: Failed to extract Bedrock server zip"
    exit 1
}

chmod +x "$SERVER_DIR/bedrock_server"

if [ ! -f "$SERVER_DIR/bedrock_server" ]; then
    echo "ERROR: bedrock_server binary not found after extraction"
    exit 1
fi

FILE_SIZE=$(ls -lh "$SERVER_DIR/bedrock_server" | awk '{print $5}')
echo "Download successful!"
echo "  Binary size: $FILE_SIZE"
echo "  Path: $SERVER_DIR/bedrock_server"

