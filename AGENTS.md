# Agent Guidelines — Minecraft Server Deployment

Single-architecture (amd64) Minecraft server with Docker Compose. Dual-stack (IPv4 + IPv6) networking. Latest stable Minecraft version (1.21.4 by default). Only `entrypoint.sh` runs; everything else is config.

## Files

| File | Purpose |
|---|---|
| `Dockerfile` | Alpine: OpenJDK 21, downloads Minecraft server jar from Mojang at build time. Entry: `/entrypoint.sh`. |
| `download_server.sh` | Fetches latest Minecraft server jar from Mojang API during Docker build. |
| `docker-bake.hcl` | Single-platform bake with registry cache. |
| `deploy.sh` | Buildx bake + `docker compose up -d`. |
| `docker-compose.yml` | Dual-stack bridge networks, security hardening. |
| `entrypoint.sh` | Entrypoint: runs Minecraft server with optimized JVM flags. |

## Deploy

```bash
IPV6_SUBNET=2001:db8:c::1:0/120 IPV6_GATEWAY=2001:db8:c::1:1 IPV6_ADDRESS=2001:db8:c::1:2 ./deploy.sh
APP_NAME=my-mc ./deploy.sh             # custom name
MAX_MEMORY=2G ./deploy.sh              # override memory (default: 1G)
```

Requires `docker` + `docker compose` on target. Build at deploy time.

## Minecraft Server Configuration

- **JVM**: OpenJDK 21 with G1GC tuned for low latency
- **Network**: Dual-stack IPv4/IPv6 via Docker bridge networks
- **Persistence**: World data stored in Docker volume
- **Ports**: 25565 TCP/UDP for Minecraft client connections

## Gotchas

- Registry credentials from environment only — never committed.
- IPv6 vars (`IPV6_SUBNET`, `IPV6_GATEWAY`, `IPV6_ADDRESS`) are required.
- Buildx builder defaults to `builder`; recreate if stale state.
- EULA is auto-accepted at startup — ensure compliance with Mojang EULA.
- World data persists in Docker volume; backup before container removal.
