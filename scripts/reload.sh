#!/usr/bin/env bash
set -euo pipefail

CONTAINER="${1:-telemt}"

if ! command -v docker >/dev/null 2>&1; then
  echo "docker CLI not found." >&2
  exit 1
fi

echo "Sending SIGHUP to container '$CONTAINER' (zero-downtime reload)..."
docker kill -s HUP "$CONTAINER" >/dev/null

if command -v curl >/dev/null 2>&1; then
  sleep 1
  if info="$(curl -fsS --max-time 3 http://127.0.0.1:9091/v1/system/info 2>/dev/null)"; then
    echo "API /v1/system/info: $info"
  else
    echo "Reload signal sent; verify logs with: docker logs --tail 20 $CONTAINER"
  fi
fi
