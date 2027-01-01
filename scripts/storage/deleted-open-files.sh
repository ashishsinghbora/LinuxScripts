#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: deleted-open-files.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Finds files that have been deleted from disk but are still held open by
  running processes (a common cause of disappearing disk space).
  Uses lsof when available, falling back to /proc/*/fd inspection.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Deleted-But-Open Files Inspector ==="
echo ""

if command -v lsof >/dev/null 2>&1; then
  out="$(lsof +L1 2>/dev/null | head -n 40 || true)"
  if [[ -n "$out" ]]; then
    printf '%s\n' "$out"
  else
    echo "No accessible deleted-but-open files reported by lsof."
  fi
  exit 0
fi

found=0
for fd in /proc/[0-9]*/fd/*; do
  [[ -L "$fd" ]] || continue
  target="$(readlink "$fd" 2>/dev/null || true)"
  if [[ "$target" == *"(deleted)"* ]]; then
    pid="${fd#/proc/}"
    pid="${pid%%/*}"
    comm="$(cat "/proc/$pid/comm" 2>/dev/null || echo unknown)"
    printf '  PID=%-7s CMD=%-18s %s\n' "$pid" "$comm" "$target"
    found=$((found + 1))
    if (( found >= 40 )); then break; fi
  fi
done
if (( found == 0 )); then
  echo "No accessible deleted-but-open files found (note: other users' processes may require root)."
fi
