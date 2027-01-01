#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: resource-hogs.sh [options]

Options:
  -h, --help         Show this help message and exit
  -n, --limit NUM    Rows per section (default: 10)

Description:
  Highlights the highest resource-consuming processes across CPU, memory,
  and open file descriptors (read-only).
EOF
  exit 0
}

LIMIT=10

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -n|--limit)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -n requires a positive integer." >&2; exit 1
      fi
      LIMIT="$2"; shift ;;
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

echo "=== Top CPU Consumers ==="
if command -v ps >/dev/null 2>&1; then
  (ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu 2>/dev/null || true) | head -n $((LIMIT + 1))
  echo ""
  echo "=== Top Memory Consumers ==="
  (ps -eo pid,user,%mem,%cpu,rss,comm --sort=-%mem 2>/dev/null || true) | head -n $((LIMIT + 1))
else
  echo "ps command not available."
fi

echo ""
echo "=== Top Open File Descriptor Counts (accessible processes) ==="
fd_rows=""
for pdir in /proc/[0-9]*; do
  [[ -d "$pdir/fd" && -r "$pdir/fd" ]] || continue
  pid="${pdir#/proc/}"
  cnt="$(find "$pdir/fd" -mindepth 1 -maxdepth 1 2>/dev/null | wc -l | tr -d '[:space:]')"
  comm="$(cat "$pdir/comm" 2>/dev/null || echo unknown)"
  fd_rows+="$(printf '%s\t%s\t%s\n' "$cnt" "$pid" "$comm")"$'\n'
done
if [[ -n "$fd_rows" ]]; then
  printf '  %-8s %-8s %s\n' "FDS" "PID" "COMMAND"
  printf '%s' "$fd_rows" | sort -rn | head -n "$LIMIT" | awk -F'\t' '{printf "  %-8s %-8s %s\n", $1, $2, $3}'
else
  echo "  (no readable /proc/*/fd entries)"
fi
