#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: route-info.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays the current routing table using ip route (or netstat -r as fallback).
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

if command -v ip >/dev/null 2>&1; then
  ip route show
elif command -v netstat >/dev/null 2>&1; then
  netstat -r
else
  echo "Error: Neither ip nor netstat commands are available to display routing information." >&2
  exit 1
fi
