#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: wifi-info.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays read-only Wi-Fi connection info (SSID, signal, frequency, bitrate)
  using nmcli, iw, iwconfig, or /proc/net/wireless. Gracefully handles systems
  without wireless hardware.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Wi-Fi Connection Info ==="
echo ""

if command -v nmcli >/dev/null 2>&1; then
  out="$(nmcli -t -f ACTIVE,SSID,BSSID,FREQ,RATE,SIGNAL,SECURITY dev wifi 2>/dev/null | grep '^yes:' || true)"
  if [[ -n "$out" ]]; then
    echo "Active connection (nmcli):"
    printf '  %s\n' "$out"
    exit 0
  fi
fi

if command -v iw >/dev/null 2>&1; then
  wdevs="$(iw dev 2>/dev/null | awk '/Interface/ {print $2}' || true)"
  if [[ -n "$wdevs" ]]; then
    while IFS= read -r dev; do
      [[ -n "$dev" ]] || continue
      echo "--- Interface: $dev ---"
      iw dev "$dev" link 2>/dev/null || true
    done <<< "$wdevs"
    exit 0
  fi
fi

if command -v iwconfig >/dev/null 2>&1; then
  iwconfig 2>/dev/null | grep -v 'no wireless extensions' || true
  exit 0
fi

if [[ -r /proc/net/wireless ]]; then
  cat /proc/net/wireless
else
  echo "No wireless tools or /proc/net/wireless available."
fi
