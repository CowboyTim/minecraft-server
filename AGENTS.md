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
| `whitelist.pl` | Bedrock: list, add or remove players in `allowlist.json` via the server console (no restart). Perl, core modules only. |

## Deploy

**Bedrock Edition (default):**
```bash
IPV6_SUBNET=2001:db8:c::1:0/120 IPV6_GATEWAY=2001:db8:c::1:1 IPV6_ADDRESS=2001:db8:c::1:2 ./deploy.sh
APP_NAME=my-mc ./deploy.sh             # custom name
BEDROCK_VERSION=1.26.71.1 ./deploy.sh # specific version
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
- **Console**: `stdin_open: true` and `tty: false` in `docker-compose.yml`, so `docker attach` reaches the BDS console

## Whitelist (allowlist)

Players are managed with `whitelist.pl` (run it on the host, not in the container):

```bash
perl whitelist.pl list
perl whitelist.pl add <gamertag> [<gamertag> ...]
perl whitelist.pl remove <gamertag> [<gamertag> ...]
```

- Set `WHITELIST=true` (e.g. in the env file used by `deploy.sh`) to enforce it. An enabled but empty list blocks everyone.
- `add`/`remove` send `allowlist add|remove <name>` to the server console through `docker attach --sig-proxy=false`. The change is live, with no restart. Replies come from `docker logs`.
- The server writes `null` (not `[]`) to `allowlist.json` when the list is empty. Readers must accept `null`.
- `docker attach` does not exit when its stdin closes, so the script wraps it in `timeout -s KILL`. The `--sig-proxy=false` flag means stopping the client does not stop the server.
- Docker refuses piped stdin on TTY containers. Keep `tty: false`, or the scripted commands fail with "stdin is not a terminal".
- Docker here has no `attach --no-stdout`; do not use it.
- Manual console: `docker attach --sig-proxy=false mc-bedrock-<APP_NAME>`. Detach with `Ctrl-c` (not `Ctrl-p Ctrl-q`, which needs a TTY). Do not detach with `Ctrl-c` unless `--sig-proxy=false` is set, or the server stops.
- The container drops all capabilities (`cap_drop: ALL`), so `chown` inside it fails. Write files as uid 1000 instead.

## Gotchas

- Registry credentials from environment only — never committed.
- IPv6 vars (`IPV6_SUBNET`, `IPV6_GATEWAY`, `IPV6_ADDRESS`) are required.
- Buildx builder defaults to `builder`; recreate if stale state.
- Bedrock `ONLINE_MODE=true` requires Xbox Live auth; use `false` for offline.
- Bedrock has no plugin API; only behavior/resource packs for customization.
- World data persists in Docker volume; backup before container removal.

