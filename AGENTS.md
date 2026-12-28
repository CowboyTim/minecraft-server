# Agent Guidelines — Minecraft Server Deployment

Single-architecture (amd64) Minecraft server with Docker Compose. Dual-stack (IPv4 + IPv6) networking. Supports both Java and Bedrock editions via separate build targets.

## Workflow

- Work directly on the main branch. Only create a feature branch when the user explicitly asks for one.

## Files

| File | Purpose |
|---|---|
| `Dockerfile` | Multi-target: `mc-server-base` (Java, OpenJDK 21) + `bedrock-server-base` (Bedrock, native binary). |
| `download_server.sh` | Java: fetches server jar from Mojang API during Docker build. |
| `download_bedrock.sh` | Bedrock: fetches official server binary from Mojang CDN during Docker build. |
| `docker-bake.hcl` | Single-platform (amd64) bake with registry cache for both targets. |
| `deploy.sh` | Buildx bake + `docker compose up -d` (Bedrock default). |
| `docker-compose.yml` | Dual-stack bridge networks, security hardening. |
| `entrypoint.sh` | Java: runs server with optimized JVM flags. |
| `entrypoint_bedrock.sh` | Bedrock: generates server.properties, runs native binary. |

## Deploy

**Bedrock Edition (default):**
```bash
IPV6_SUBNET=2001:db8:c::1:0/120 IPV6_GATEWAY=2001:db8:c::1:1 IPV6_ADDRESS=2001:db8:c::1:2 ./deploy.sh
APP_NAME=my-mc ./deploy.sh             # custom name
BEDROCK_VERSION=1.21.40.01 ./deploy.sh # specific version
```

**Java Edition:**
```bash
docker buildx bake -f docker-bake.hcl local
APP_NAME=my-mc DOCKER_IMAGE=local/minecraft/server:latest docker compose up -d
```

Requires `docker` + `docker compose` on target. Build at deploy time.

## Build Targets (docker-bake.hcl)

| Target | Image | Edition | Protocol | Port |
|---|---|---|---|---|
| `mc-server-base` | `local/minecraft/server` | Java | TCP | 25565 |
| `bedrock-server-base` | `local/minecraft/bedrock` | Bedrock | UDP | 19132 |

## Bedrock Server Configuration

- **Binary**: Official Mojang Bedrock Dedicated Server (BDS), native Linux x86_64
- **Network**: Dual-stack IPv4/IPv6 via Docker bridge networks, **UDP 19132**
- **Base image**: `debian:bookworm-slim` (BDS needs glibc; Alpine/musl is unsupported)
- **Binary**: baked into the image at build time; build fails if the download fails. No runtime download.
- **Persistence**: worlds in volume `mc-world-*` (`/bedrock/world`); config in volume `mc-config-*` (`/bedrock/config`)
- **Config**: `server.properties` regenerated from env vars on every start (overwrites manual edits)
- **User**: runs as non-root `bedrock` (uid 1000)

## Gotchas

- Registry credentials from environment only — never committed.
- IPv6 vars (`IPV6_SUBNET`, `IPV6_GATEWAY`, `IPV6_ADDRESS`) are required.
- Buildx builder defaults to `builder`; recreate if stale state.
- Bedrock `ONLINE_MODE=true` requires Xbox Live auth; use `false` for offline.
- Bedrock has no plugin API; only behavior/resource packs for customization.
- World data persists in Docker volume; backup before container removal.

