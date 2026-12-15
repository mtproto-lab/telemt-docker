#!/usr/bin/env bash
set -euo pipefail

# Host-level TCP BBR configuration (cannot be applied inside unprivileged Docker containers).
APPLY=false
if [[ "${1:-}" == "--apply" ]]; then
  APPLY=true
fi

CONF_CONTENT=$(cat <<'EOF'
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
EOF
)

if [[ "$APPLY" != "true" ]]; then
  echo "[dry-run] Would write /etc/sysctl.d/99-telemt-bbr.conf:"
  echo "$CONF_CONTENT"
  echo ""
  echo "Run with --apply as root to enable BBR on the host."
  exit 0
fi

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run --apply as root." >&2
  exit 1
fi

printf '%s\n' "$CONF_CONTENT" > /etc/sysctl.d/99-telemt-bbr.conf
sysctl --system >/dev/null
sysctl net.core.default_qdisc net.ipv4.tcp_congestion_control
