#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: bandwidth-monitor.sh [options] [interface]

Options:
  -h, --help        Show this help message and exit
  -n, --count NUM   Number of samples (default: 1)
  -i, --interval S  Sampling interval in seconds (default: 1)

Description:
  Measures real-time RX/TX bandwidth rates (KiB/s) directly from
  /sys/class/net byte counters with zero external dependencies.
EOF
  exit 0
}

IFACE=""
COUNT=1
INTERVAL=1

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -n|--count)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -n requires a positive integer." >&2; exit 1
      fi
      COUNT="$2"; shift ;;
    -i|--interval)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -i requires a positive integer." >&2; exit 1
      fi
      INTERVAL="$2"; shift ;;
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

if [[ -z "$IFACE" ]]; then
  if command -v ip >/dev/null 2>&1; then
    IFACE="$(ip route show default 2>/dev/null | awk '/^default/ {print $5; exit}' || true)"
  fi
  if [[ -z "$IFACE" ]]; then
    for dev in /sys/class/net/*; do
      [[ -d "$dev" ]] || continue
      name="$(basename "$dev")"
      if [[ "$name" != "lo" && -r "$dev/operstate" && "$(< "$dev/operstate")" == "up" ]]; then
        IFACE="$name"
        break
      fi
    done
  fi
  IFACE="${IFACE:-lo}"
fi

RX_FILE="/sys/class/net/$IFACE/statistics/rx_bytes"
TX_FILE="/sys/class/net/$IFACE/statistics/tx_bytes"
if [[ ! -r "$RX_FILE" || ! -r "$TX_FILE" ]]; then
  echo "Error: Interface '$IFACE' counters not readable." >&2
  exit 1
fi

echo "=== Bandwidth Monitor: $IFACE (${INTERVAL}s interval) ==="
printf '  %-10s %14s %14s\n' "SAMPLE" "RX (KiB/s)" "TX (KiB/s)"
for ((s = 1; s <= COUNT; s++)); do
  r1="$(< "$RX_FILE")"; t1="$(< "$TX_FILE")"
  sleep "$INTERVAL"
  r2="$(< "$RX_FILE")"; t2="$(< "$TX_FILE")"
  awk -v s="$s" -v c="$COUNT" -v dr=$((r2 - r1)) -v dt=$((t2 - t1)) -v iv="$INTERVAL" \
    'BEGIN { printf "  %d/%-8d %14.2f %14.2f\n", s, c, dr/1024/iv, dt/1024/iv }'
done
