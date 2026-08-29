# minecraft-server — Docker IPv6 Minecraft Server

Single-architecture (amd64) Minecraft server with Docker Compose. Dual-stack networking (IPv4 + IPv6). Latest stable Minecraft version.

## Quick Start

```bash
IPV6_SUBNET=2001:db8:c::1:0/120 IPV6_GATEWAY=2001:db8:c::1:1 IPV6_ADDRESS=2001:db8:c::1:2 ./deploy.sh
APP_NAME=my-mc ./deploy.sh          # custom name
MAX_MEMORY=2G ./deploy.sh           # override memory (default: 1G)
```

**Prerequisites:** docker and `docker compose` plugin on target host. Build happens at deploy time; no pre-built images.

## How It Works

```
[client] → Minecraft server (10.99.5.x:25565)
                        → Minecraft server (${IPV6_SUBNET}:25565)
```

### Components

- **Dockerfile** — Alpine image: OpenJDK 21, downloads Minecraft server jar from Mojang at build time. Entrypoint `/entrypoint.sh`.
- **download_server.sh** — Fetches latest Minecraft server jar from Mojang's API during Docker build.
- **docker-bake.hcl** — Single-platform bake with registry cache.
- **deploy.sh** — Buildx bake + `docker compose up -d`.
- **docker-compose.yml** — Dual-stack bridge networks (dmz-ipv4 + dmz-ipv6), single service.
- **entrypoint.sh** — Entrypoint: runs Minecraft server with optimized JVM flags.

## Configuration

### Environment Variables (deploy.sh)

| Variable | Default | Description |
|---|---|---|
| `WORKSPACE` | `${BASH_SOURCE%/*}` | Build context directory |
| `APP_NAME` | `minecraft` | Network and volume name prefix |
| `DOCKER_IMAGE` | `local/minecraft/server:latest` | Image name and tag |
| `IPV6_SUBNET` | — *(required)* | IPv6 subnet (e.g. `2001:db8:c::1:0/120`) |
| `IPV6_GATEWAY` | — *(required)* | IPv6 gateway IP (e.g. `2001:db8:c::1:1`) |
| `IPV6_ADDRESS` | — *(required)* | IPv6 address for the server (e.g. `2001:db8:c::1:2`) |
| `MAX_MEMORY` | `1G` | Max JVM heap size |
| `MIN_MEMORY` | `512M` | Min JVM heap size |
| `SERVER_PORT` | `25565` | Minecraft server port |
| `MAX_PLAYERS` | `20` | Max player count |
| `VIEW_DISTANCE` | `10` | Server view distance |
| `PVP` | `true` | Enable PVP |
| `DIFFICULTY` | `normal` | Server difficulty |
| `MODE` | `survival` | Game mode |

### Key JVM Settings

- G1GC garbage collector with tuned parameters
- IPv6 enabled (`preferIPv6Addresses=true`)
- Prefers IPv4 stack for DNS resolution (`preferIPv4Stack=true`)
- Pre-touch memory pages for performance

## File Reference

```
├── Dockerfile          # Alpine base, OpenJDK 21, downloads Minecraft server at build time
├── download_server.sh  # Fetches Minecraft server jar from Mojang API during build
├── docker-bake.hcl     # Single-platform bake with registry cache  
├── docker-compose.yml  # Compose: dual-stack bridge + service spec
├── deploy.sh           # Build + compose up
├── entrypoint.sh       # Entrypoint: runs pre-downloaded Minecraft server
├── .dockerignore       # Files to exclude from Docker build
├── .gitignore          # Editor backups and temp files
└── README.md           # This file
```

## Architecture Notes

- **Network**: Two bridge networks — `dmz-ipv4` (10.99.5.0/24, NAT masquerade) and `dmz-ipv6` (routed gateway mode, internal only).
- **Deployment mode**: Single container on the host, `restart: always`.
- **World data**: Persisted in Docker volume `mc-world-${APP_NAME}`.
- **Image push**: buildx bake uses registry as both cache-from and output (`type=image,cache-to=registry`). BuildKit enabled.

## Known Issues / TODO

- Entry point hardcodes EULA acceptance (`-eula true`) — ensure you have an EULA agreement.
- No automatic world backup — consider adding volume snapshots.
- JVM memory tuning may need adjustment for larger worlds or more players.
