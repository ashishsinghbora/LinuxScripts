#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: disk-usage.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays human-readable disk usage for mounted filesystems,
  excluding virtual temporary filesystems when supported by df.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

if ! command -v df >/dev/null 2>&1; then
  echo "Error: 'df' command not found." >&2
  exit 1
fi

echo "Disk usage:"
echo ""

if df -hT --exclude-type=tmpfs --exclude-type=devtmpfs >/dev/null 2>&1; then
  df -hT --exclude-type=tmpfs --exclude-type=devtmpfs
elif df -hT >/dev/null 2>&1; then
  df -hT
else
  df -h
fi
