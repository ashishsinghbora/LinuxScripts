#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: old-logs-analyzer.sh [options]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Log directory to scan (default: /var/log)
  --days NUM      Report files older than NUM days (default: 30)

Description:
  READ-ONLY analyzer listing rotated/compressed and old log files along with
  total directory disk usage. Never deletes any logs.
EOF
  exit 0
}

DIR="/var/log"
DAYS=30

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      DIR="$2"; shift ;;
    --days)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[0-9]+$ ]]; then
        echo "Error: --days requires a non-negative integer." >&2; exit 1
      fi
      DAYS="$2"; shift ;;
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

if [[ ! -d "$DIR" ]]; then
  echo "Error: Directory '$DIR' does not exist." >&2
  exit 1
fi

echo "=== Old & Rotated Log Analyzer: '$DIR' (Read-Only) ==="
echo "Total size : $(du -sh "$DIR" 2>/dev/null | cut -f1 || echo unknown)"
echo ""

echo "--- Rotated / compressed logs (*.gz, *.xz, *.bz2, *.old, *.[0-9]) ---"
rotated="$(find "$DIR" -type f \( -name '*.gz' -o -name '*.xz' -o -name '*.bz2' -o -name '*.old' -o -name '*.[0-9]' \) 2>/dev/null | head -n 30 || true)"
if [[ -n "$rotated" ]]; then
  printf '%s\n' "$rotated" | sed 's/^/  /'
else
  echo "  None found."
fi

echo ""
echo "--- Log files older than $DAYS day(s) ---"
old="$(find "$DIR" -type f -mtime +"$DAYS" 2>/dev/null | head -n 30 || true)"
if [[ -n "$old" ]]; then
  printf '%s\n' "$old" | sed 's/^/  /'
else
  echo "  None found."
fi
echo ""
echo "Note: Read-only analysis; no log files were modified or removed."
