#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: arp-inspector.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays the ARP / neighbour table using 'ip neigh', falling back to
  'arp -n' or /proc/net/arp.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== ARP / Neighbour Table ==="
echo ""
if command -v ip >/dev/null 2>&1; then
  ip neigh show || true
elif command -v arp >/dev/null 2>&1; then
  arp -n || true
elif [[ -r /proc/net/arp ]]; then
  cat /proc/net/arp
else
  echo "Error: No ARP/neighbour inspection source available." >&2
  exit 1
fi
