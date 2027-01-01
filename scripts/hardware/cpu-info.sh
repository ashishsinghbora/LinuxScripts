#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: cpu-info.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays CPU information using lscpu (if available) and /proc/cpuinfo.
  The script is read-only and safe to run on any Linux system.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== lscpu output (if available) ==="
if command -v lscpu >/dev/null 2>&1; then
  lscpu
else
  echo "lscpu not found."
fi

echo ""
echo "=== /proc/cpuinfo (first 20 lines) ==="
if [[ -r /proc/cpuinfo ]]; then
  head -n 20 /proc/cpuinfo
else
  echo "/proc/cpuinfo not readable."
fi
