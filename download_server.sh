#!/bin/bash
set -e

MINECRAFT_VERSION=${MINECRAFT_VERSION:-1.21.4}
JAR_PATH="/minecraft/server/minecraft-server.jar"

echo "=== Minecraft Server JAR Download ==="
echo "Version: $MINECRAFT_VERSION"

# Step 1: Fetch version manifest
MANIFEST_URL="https://launchermeta.mojang.com/mc/game/version_manifest.json"
echo "Fetching version manifest from Mojang..."

VERSION_MANIFEST=$(curl -s "$MANIFEST_URL") || {
    echo "ERROR: Failed to connect to Mojang API at $MANIFEST_URL"
    exit 1
}

if [ -z "$VERSION_MANIFEST" ]; then
    echo "ERROR: Version manifest is empty"
    exit 1
fi

# Step 2: Find target version URL using python3 for proper JSON parsing
echo "Resolving version $MINECRAFT_VERSION..."

TARGET_MANIFEST_URL=$(python3 << PYEOF
import json, sys

manifest_data = json.loads("""$(echo "$VERSION_MANIFEST" | head -500)""")

target_version = None
for version in manifest_data.get('versions', []):
    if version['id'] == '$MINECRAFT_VERSION':
        target_version = version['url']
        break

if not target_version:
    print("WARNING: Version $MINECRAFT_VERSION not found. Using latest stable.", file=sys.stderr)
    latest = manifest_data.get('latest', {})
    target_version = latest.get('release', latest.get('snapshot')) or manifest_data['versions'][0]['url']

print(target_version)
PYEOF
)

if [ -z "$TARGET_MANIFEST_URL" ]; then
    echo "ERROR: Could not resolve any valid version URL"
    exit 1
fi

echo "Manifest URL: ${TARGET_MANIFEST_URL:0:80}..."

# Step 3: Fetch the specific version's manifest to get server jar URL
echo "Fetching version-specific manifest..."

VERSION_DATA=$(curl -s "$TARGET_MANIFEST_URL") || {
    echo "ERROR: Failed to fetch version manifest data"
    exit 1
}

if [ -z "$VERSION_DATA" ]; then
    echo "ERROR: Version manifest data is empty"  
    exit 1
fi

# Step 4: Extract server jar URL using python3 JSON parsing
JAR_URL=$(python3 << PYEOF2
import json, sys

try:
    data = json.loads("""$(echo "$VERSION_DATA" | head -500)""")
    
    # Try multiple extraction methods
    if 'downloads' in data and 'server' in data['downloads']:
        print(data['downloads']['server']['url'])
    elif 'server' in data and isinstance(data['server'], dict):
        print(data['server'].get('url', ''))
    else:
        print('')
except Exception as e:
    print(f"ERROR: JSON parsing failed: {e}", file=sys.stderr)
    print('')
PYEOF2
)

if [ -z "$JAR_URL" ]; then
    echo "ERROR: Could not extract server JAR URL from version manifest"
    exit 1
fi

echo "Downloading server JAR from Mojang..."
curl -sL "$JAR_URL" -o "$JAR_PATH" || {
    echo "ERROR: Failed to download Minecraft server JAR from $JAR_URL"
    exit 1
}

# Step 5: Verify the download
if [ ! -s "$JAR_PATH" ]; then
    echo "ERROR: Downloaded file is empty or corrupted"
    exit 1
fi

FILE_SIZE=$(ls -lh "$JAR_PATH" | awk '{print $5}')

echo "Download successful!"
echo "  File size: $FILE_SIZE"  
echo "  Path: $JAR_PATH"

