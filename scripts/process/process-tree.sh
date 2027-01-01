#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: process-tree.sh [options] [pid]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays the process hierarchy using pstree, 'ps -ef --forest', or
  a basic PID/PPID listing fallback on minimal systems.
EOF
  exit 0
}

ROOT_PID=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$ROOT_PID" && "$1" =~ ^[0-9]+$ ]]; then
        ROOT_PID="$1"
      else
        echo "Error: Invalid PID argument: $1" >&2; exit 1
      fi
      ;;
  esac
  shift
done

if command -v pstree >/dev/null 2>&1; then
  if [[ -n "$ROOT_PID" ]]; then
    pstree -p "$ROOT_PID"
  else
    pstree -p
  fi
elif command -v ps >/dev/null 2>&1 && ps -eo pid,ppid,user,comm --forest >/dev/null 2>&1; then
  ps -eo pid,ppid,user,comm --forest
elif command -v ps >/dev/null 2>&1; then
  ps -eo pid,ppid,user,comm
else
  echo "Error: Neither pstree nor ps is available." >&2
  exit 1
fi
