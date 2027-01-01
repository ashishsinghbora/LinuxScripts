#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: disk-io-monitor.sh [options]

Options:
  -h, --help         Show this help message and exit
  -n, --count NUM    Number of samples (default: 1)
  -i, --interval S   Interval in seconds (default: 1)

Description:
  Displays block device I/O activity using iostat if installed, otherwise
  computes read/write sector rates directly from /proc/diskstats.
EOF
  exit 0
}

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
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

if command -v iostat >/dev/null 2>&1; then
  iostat -dx "$INTERVAL" "$COUNT"
  exit 0
fi

if [[ ! -r /proc/diskstats ]]; then
  echo "Error: Neither iostat nor /proc/diskstats is available." >&2
  exit 1
fi

for ((s = 1; s <= COUNT; s++)); do
  snap1="$(cat /proc/diskstats)"
  sleep "$INTERVAL"
  snap2="$(cat /proc/diskstats)"
  echo "=== Disk I/O Sample $s/$COUNT (delta over ${INTERVAL}s) ==="
  printf '  %-14s %12s %12s %12s %12s\n' "DEVICE" "READS/s" "WRITES/s" "READ_KB/s" "WRITE_KB/s"
  awk -v iv="$INTERVAL" '
    NR == FNR {
      r[$3]=$4; rs[$3]=$6; w[$3]=$8; ws[$3]=$10
      next
    }
    $3 ~ /^(sd[a-z]+|nvme[0-9]+n[0-9]+|vd[a-z]+|mmcblk[0-9]+)$/ {
      d=$3
      dr=($4-r[d])/iv; dw=($8-w[d])/iv
      rk=(($6-rs[d])*512/1024)/iv
      wk=(($10-ws[d])*512/1024)/iv
      printf "  %-14s %12.1f %12.1f %12.1f %12.1f\n", d, dr, dw, rk, wk
    }
  ' <(printf '%s\n' "$snap1") <(printf '%s\n' "$snap2")
done
