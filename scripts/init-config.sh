#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXAMPLE="$ROOT_DIR/config/config.toml.example"
TARGET="$ROOT_DIR/config/config.toml"
TLSFRONT_DIR="$ROOT_DIR/config/tlsfront"

if [[ -f "$TARGET" ]]; then
  echo "config/config.toml already exists; refusing to overwrite." >&2
  exit 1
fi

if ! command -v openssl >/dev/null 2>&1; then
  echo "openssl is required to generate a 32-hex key." >&2
  exit 1
fi

KEY="$(openssl rand -hex 16)"
mkdir -p "$TLSFRONT_DIR"
sed "s/0123456789abcdef0123456789abcdef/$KEY/" "$EXAMPLE" > "$TARGET"
chmod 640 "$TARGET"
chmod 750 "$ROOT_DIR/config" "$TLSFRONT_DIR"

if [[ "$(id -u)" -eq 0 ]]; then
  chown -R 65532:65532 "$ROOT_DIR/config"
else
  echo "Note: running as non-root; if Docker container UID 65532 cannot write to ./config, run: sudo chown -R 65532:65532 \"$ROOT_DIR/config\""
fi

echo "Created $TARGET with a fresh 32-hex key."
echo "Next: set censorship.tls_domain in $TARGET and start with: docker compose up -d"
