# minecraft-server — Docker IPv6 Minecraft Server (Bedrock Edition)

Single-architecture (amd64) Minecraft Bedrock Dedicated Server with Docker Compose. Dual-stack networking (IPv4 + IPv6). Latest stable Bedrock version.

## Quick Start

```bash
IPV6_SUBNET=2001:db8:c::1:0/120 IPV6_GATEWAY=2001:db8:c::1:1 IPV6_ADDRESS=2001:db8:c::1:2 ./deploy.sh
APP_NAME=my-mc ./deploy.sh          # custom name
BEDROCK_VERSION=1.21.40.01 ./deploy.sh  # specific version
```

**Prerequisites:** docker and `docker compose` plugin on target host. Build happens at deploy time; no pre-built images.

## Supported Editions

This project builds two server images via docker-bake.hcl:

| Target | Image | Protocol | Port | Description |
|--------|-------|----------|------|-------------|
| `mc-server-base` | `local/minecraft/server` | TCP | 25565 | Java Edition (vanilla) |
| `bedrock-server-base` | `local/minecraft/bedrock` | UDP | 19132 | Bedrock Edition (official BDS) |

**Default deploy.sh uses Bedrock Edition.** To deploy Java Edition instead:
```bash
docker buildx bake -f docker-bake.hcl local
APP_NAME=my-mc DOCKER_IMAGE=local/minecraft/server:latest docker compose up -d
```

## How It Works

```
[Bedrock client] → Bedrock Server (10.99.5.x:19132/UDP)
                          → Bedrock Server (${IPV6_SUBNET}:19132/UDP)
```

### Components

- **Dockerfile** — Multi-target: `mc-server-base` (Java) + `bedrock-server-base` (Bedrock)
- **docker-bake.hcl** — Single-platform (amd64) bake with registry cache for both targets
- **deploy.sh** — Buildx bake + `docker compose up -d` (Bedrock by default)
- **docker-compose.yml** — Dual-stack bridge networks (dmz-ipv4 + dmz-ipv6), single Bedrock service
- **download_bedrock.sh** — Fetches official Bedrock server binary from Mojang CDN at build time
- **entrypoint_bedrock.sh** — Entrypoint: runs Bedrock server with generated server.properties

## Configuration

### Environment Variables (deploy.sh)

| Variable | Default | Description |
|---|---|---|
| `WORKSPACE` | `${BASH_SOURCE%/*}` | Build context directory |
| `APP_NAME` | `minecraft` | Network and volume name prefix |
| `DOCKER_IMAGE` | `local/minecraft/bedrock:latest` | Image name and tag |
| `IPV6_SUBNET` | — *(required)* | IPv6 subnet (e.g. `2001:db8:c::1:0/120`) |
| `IPV6_GATEWAY` | — *(required)* | IPv6 gateway IP (e.g. `2001:db8:c::1:1`) |
| `IPV6_ADDRESS` | — *(required)* | IPv6 address for the server (e.g. `2001:db8:c::1:2`) |
| `BEDROCK_VERSION` | `1.21.40.01` | Bedrock server version |

### Bedrock Server Environment Variables

| Variable | Default | Description |
|---|---|---|
| `SERVER_PORT` | `19132` | UDP port (IPv4 + IPv6) |
| `SERVER_NAME` | `Bedrock Server` | Server display name |
| `GAMEMODE` | `survival` | survival/creative/adventure |
| `DIFFICULTY` | `normal` | peaceful/easy/normal/hard |
| `MAX_PLAYERS` | `20` | Max concurrent players |
| `LEVEL_NAME` | `world` | World folder name |
| `ONLINE_MODE` | `true` | Xbox Live authentication |
| `WHITELIST` | `false` | Enable whitelist |
| `PVP` | `true` | Enable PVP |

## File Reference

```
├── Dockerfile              # Multi-target: Java + Bedrock
├── docker-bake.hcl         # Single-platform bake with registry cache
├── docker-compose.yml      # Compose: dual-stack bridge + Bedrock service
├── deploy.sh               # Build + compose up (Bedrock default)
├── download_server.sh      # Java: fetches server jar from Mojang API
├── download_bedrock.sh     # Bedrock: fetches binary from Mojang CDN
├── entrypoint.sh           # Java: runs server with JVM flags
├── entrypoint_bedrock.sh   # Bedrock: runs native binary
├── .dockerignore           # Files to exclude from Docker build
├── .gitignore              # Editor backups and temp files
└── README.md               # This file
```

## Architecture Notes

- **Network**: Two bridge networks — `dmz-ipv4` (10.99.5.0/24, NAT masquerade) and `dmz-ipv6` (routed gateway mode, internal only).
- **Deployment mode**: Single container on the host, `restart: always`.
- **World data**: Persisted in Docker volume `mc-world-${APP_NAME}` (mounted at `/bedrock/world`, symlinked as the server's `worlds/` directory).
- **Config**: `server.properties`, `allowlist.json` and `permissions.json` persist in volume `mc-config-${APP_NAME}`. `server.properties` is regenerated from the env vars on every start, so restart the container after changing them. Edits made directly to `server.properties` are overwritten.
- **Upgrading Bedrock**: the server binary is part of the image. Change `BEDROCK_VERSION` and rebuild with `deploy.sh`; the world and config volumes are kept.
- **Migrating from the old layout**: older deployments used volume `mc-server-data-${APP_NAME}`. Copy its `server.properties`, `allowlist.json` and `permissions.json` into `mc-config-${APP_NAME}` before the first start, or the settings are regenerated from defaults.
- **Protocol**: Bedrock uses **UDP** on port 19132 (both IPv4 and IPv6).
- **Image push**: buildx bake uses registry as both cache-from and output. BuildKit enabled.

## Known Issues / TODO

- Bedrock server is closed-source; no plugin/mod support beyond behavior packs
- `ONLINE_MODE=true` requires Xbox Live auth; set `false` for offline/cracked clients
- No automatic world backup — consider adding volume snapshots
- IPv6 requires host kernel support and proper routing

