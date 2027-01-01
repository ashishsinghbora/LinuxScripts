#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: interface-monitor.sh [options] [interface]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays link state, MTU, RX/TX byte counts, packet counts, errors, and
  drops for network interfaces using /sys/class/net.
EOF
  exit 0
}

IFACE=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$IFACE" ]]; then
        IFACE="$1"
      else
        echo "Error: Unexpected argument: $1" >&2; exit 1
      fi
      ;;
  esac
  shift
done

if [[ ! -d /sys/class/net ]]; then
  echo "Error: /sys/class/net not available." >&2
  exit 1
fi

echo "=== Network Interface Monitor ==="
echo ""
printf '  %-14s %-8s %-6s %14s %14s %8s %8s\n' "IFACE" "STATE" "MTU" "RX_BYTES" "TX_BYTES" "RX_ERR" "TX_ERR"
found=0
for dev in /sys/class/net/*; do
  [[ -d "$dev" ]] || continue
  name="$(basename "$dev")"
  if [[ -n "$IFACE" && "$name" != "$IFACE" ]]; then
    continue
  fi
  found=1
  state="$(cat "$dev/operstate" 2>/dev/null || echo unknown)"
  mtu="$(cat "$dev/mtu" 2>/dev/null || echo 0)"
  rx_b="$(cat "$dev/statistics/rx_bytes" 2>/dev/null || echo 0)"
  tx_b="$(cat "$dev/statistics/tx_bytes" 2>/dev/null || echo 0)"
  rx_e="$(cat "$dev/statistics/rx_errors" 2>/dev/null || echo 0)"
  tx_e="$(cat "$dev/statistics/tx_errors" 2>/dev/null || echo 0)"
  printf '  %-14s %-8s %-6s %14s %14s %8s %8s\n' "$name" "$state" "$mtu" "$rx_b" "$tx_b" "$rx_e" "$tx_e"
done

if [[ -n "$IFACE" && "$found" -eq 0 ]]; then
  echo "Error: Interface '$IFACE' not found." >&2
  exit 1
fi
