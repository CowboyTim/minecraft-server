#!/usr/bin/env bash
# Add, remove or list players in the Bedrock allowlist (allowlist.json).
#
#   ./whitelist.sh list
#   ./whitelist.sh add <gamertag> [<gamertag> ...]
#   ./whitelist.sh remove <gamertag> [<gamertag> ...]
#
# Uses APP_NAME (default: minecraft) to find the container mc-bedrock-<APP_NAME>.
# The server is restarted after a change so the new list takes effect.
set -euo pipefail

APP_NAME=${APP_NAME:-minecraft}
CONTAINER="mc-bedrock-${APP_NAME}"
REMOTE_FILE=/bedrock/config/allowlist.json

usage() {
  sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-1}"
}

[[ $# -ge 1 ]] || usage
cmd=$1
shift

case "$cmd" in
  list | add | remove) ;;
  -h | --help | help) usage 0 ;;
  *) echo "unknown command: $cmd" >&2; usage ;;
esac

if [[ "$cmd" != list && $# -eq 0 ]]; then
  echo "give at least one gamertag" >&2
  usage
fi

docker inspect "$CONTAINER" >/dev/null 2>&1 || {
  echo "container $CONTAINER is not running / does not exist" >&2
  exit 1
}

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT
local_file="$tmp_dir/allowlist.json"

# Fetch the current list; start with an empty list if the file is missing.
if docker cp "$CONTAINER:$REMOTE_FILE" "$local_file" 2>/dev/null; then
  :
else
  echo "[]" > "$local_file"
fi

# Apply the change on the host. Prints the resulting names on stdout,
# status messages on stderr.
result=$(python3 - "$cmd" "$local_file" "$@" <<'PY'
import json
import sys

cmd, path, *names = sys.argv[1:]
with open(path) as f:
    entries = json.load(f)

def key(name):
    return name.casefold()

current = {key(e["name"]) for e in entries}

if cmd == "add":
    for name in names:
        if key(name) in current:
            print(f"already on the list: {name}", file=sys.stderr)
            continue
        entries.append({"name": name, "ignoresPlayerLimit": False})
        current.add(key(name))
        print(f"added: {name}", file=sys.stderr)
elif cmd == "remove":
    wanted = {key(n) for n in names}
    for name in names:
        if key(name) not in current:
            print(f"not on the list: {name}", file=sys.stderr)
    before = len(entries)
    entries = [e for e in entries if key(e["name"]) not in wanted]
    print(f"removed {before - len(entries)} entr(y/ies)", file=sys.stderr)

with open(path, "w") as f:
    json.dump(entries, f, indent=2)
    f.write("\n")

for e in sorted(entries, key=lambda e: e["name"].casefold()):
    print(e["name"])
PY
)

if [[ "$cmd" == list ]]; then
  if [[ -z "$result" ]]; then
    echo "(allowlist is empty)"
  else
    echo "$result"
  fi
  exit 0
fi

# Write back as the server user (uid 1000), via a temp file and a rename, so the
# new file is owned by uid 1000 without chown (the container drops CAP_CHOWN).
# The write goes through stdin so no docker cp ownership is involved.
docker exec -i -u 1000:1000 "$CONTAINER" \
  sh -c 'cat > "$1.tmp" && mv -f "$1.tmp" "$1"' sh "$REMOTE_FILE" < "$local_file"
docker restart "$CONTAINER" >/dev/null

echo "current allowlist:"
if [[ -z "$result" ]]; then
  echo "  (empty)"
else
  while IFS= read -r line; do echo "  $line"; done <<<"$result"
fi
echo "server restarted; players connected at the moment were disconnected"
