#!/usr/bin/env bash
set -euo pipefail

# Host-level nftables template for optional TCP MSS clamping on outbound SYN/SYN-ACK packets.
# MSS clamping belongs on the Linux host firewall, not inside Docker Compose.
MSS="${1:-1360}"
PORT="${2:-443}"

cat <<EOF
# Dry-run nftables snippet (save to /etc/nftables.d/telemt-mss.nft and review before applying):
table inet telemt_mss {
    chain postrouting_clamp {
        type filter hook postrouting priority mangle; policy accept;
        tcp sport $PORT tcp flags syn / syn,rst counter tcp option maxseg size set $MSS
    }
}
EOF
