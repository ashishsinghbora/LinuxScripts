#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: interface-config.sh [options] [interface]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays detailed configuration for each network interface: IP addresses,
  MAC address, MTU, operational state, link speed, and driver (read-only).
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

echo "=== Network Interface Configuration ==="
echo ""

found=0
for dev in /sys/class/net/*; do
  [[ -d "$dev" ]] || continue
  name="$(basename "$dev")"
  if [[ -n "$IFACE" && "$name" != "$IFACE" ]]; then
    continue
  fi
  found=1
  state="$(cat "$dev/operstate" 2>/dev/null || echo unknown)"
  mac="$(cat "$dev/address" 2>/dev/null || echo unknown)"
  mtu="$(cat "$dev/mtu" 2>/dev/null || echo unknown)"
  speed="$(cat "$dev/speed" 2>/dev/null || echo N/A)"
  driver="N/A"
  if [[ -L "$dev/device/driver" ]]; then
    driver="$(basename "$(readlink "$dev/device/driver")")"
  fi
  echo "--- $name ---"
  echo "  State  : $state"
  echo "  MAC    : $mac"
  echo "  MTU    : $mtu"
  echo "  Speed  : ${speed}"
  echo "  Driver : $driver"
  if command -v ip >/dev/null 2>&1; then
    addrs="$(ip -o addr show dev "$name" 2>/dev/null | awk '{print $3, $4}' || true)"
    if [[ -n "$addrs" ]]; then
      while IFS= read -r a; do
        printf '  Addr   : %s\n' "$a"
      done <<< "$addrs"
    fi
  fi
  echo ""
done

if [[ -n "$IFACE" && "$found" -eq 0 ]]; then
  echo "Error: Interface '$IFACE' not found." >&2
  exit 1
fi
