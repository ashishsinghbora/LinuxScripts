#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: journal-viewer.sh [options]

Options:
  -h, --help         Show this help message and exit
  -n, --lines NUM    Number of recent lines (default: 40)
  -u, --unit UNIT    Filter by systemd unit name
  -p, --priority PR  Minimum priority (err, warning, info, debug, crit)
  -b, --boot         Show entries from current boot only

Description:
  Read-only log viewer using journalctl when available, falling back to
  standard files in /var/log/ on non-systemd systems.
EOF
  exit 0
}

LINES=40
UNIT=""
PRIORITY=""
THIS_BOOT=false

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -n|--lines)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -n requires a positive integer." >&2; exit 1
      fi
      LINES="$2"; shift ;;
    -u|--unit)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      UNIT="$2"; shift ;;
    -p|--priority)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      PRIORITY="$2"; shift ;;
    -b|--boot) THIS_BOOT=true ;;
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

if command -v journalctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
  declare -a CMD=(journalctl --no-pager -n "$LINES")
  $THIS_BOOT && CMD+=(-b)
  [[ -n "$UNIT" ]] && CMD+=(-u "$UNIT")
  [[ -n "$PRIORITY" ]] && CMD+=(-p "$PRIORITY")
  "${CMD[@]}" || echo "Note: Some journal entries may require elevated privileges."
  exit 0
fi

echo "systemd journal not active; checking /var/log fallbacks..."
for log in /var/log/syslog /var/log/messages /var/log/dmesg /var/log/auth.log; do
  if [[ -r "$log" ]]; then
    echo "--- $log (last $LINES lines) ---"
    tail -n "$LINES" "$log"
    exit 0
  fi
done
echo "No readable system log files found."
