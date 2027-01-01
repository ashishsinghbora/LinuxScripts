#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: process-monitor.sh [options]

Options:
  -h, --help         Show this help message and exit
  -n, --count NUM    Number of snapshots (default: 1)
  -i, --interval S   Interval in seconds (default: 2)
  -l, --limit NUM    Number of processes to show (default: 15)
  -s, --sort FIELD   Sort field: cpu or mem (default: cpu)

Description:
  Snapshot or repeating process monitor sorted by CPU or memory usage.
EOF
  exit 0
}

COUNT=1
INTERVAL=2
LIMIT=15
SORT_FIELD="cpu"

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
    -l|--limit)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -l requires a positive integer." >&2; exit 1
      fi
      LIMIT="$2"; shift ;;
    -s|--sort)
      case "${2-}" in
        cpu|mem) SORT_FIELD="$2"; shift ;;
        *) echo "Error: -s must be 'cpu' or 'mem'." >&2; exit 1 ;;
      esac ;;
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

if ! command -v ps >/dev/null 2>&1; then
  echo "Error: 'ps' command not found." >&2
  exit 1
fi

for ((iter = 1; iter <= COUNT; iter++)); do
  echo "=== Process Monitor $iter/$COUNT ($(date '+%H:%M:%S')) | sort=%${SORT_FIELD} ==="
  if ps -eo pid,user,%cpu,%mem,stat,comm --sort=-%"$SORT_FIELD" >/dev/null 2>&1; then
    ps -eo pid,user,%cpu,%mem,stat,comm --sort=-%"$SORT_FIELD" | head -n $((LIMIT + 1))
  else
    ps -eo pid,user,stat,comm 2>/dev/null | head -n $((LIMIT + 1)) || ps | head -n $((LIMIT + 1))
  fi
  if (( iter < COUNT )); then
    echo ""
    sleep "$INTERVAL"
  fi
done
