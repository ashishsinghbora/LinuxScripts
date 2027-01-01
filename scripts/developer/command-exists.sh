#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: command-exists.sh [options] <command>

Check whether a command exists in PATH.

Options:
  -h, --help   Show this help message and exit
EOF
  exit 0
}

if [[ $# -eq 1 && ( "$1" == "-h" || "$1" == "--help" ) ]]; then
  show_help
fi

if [[ $# -ne 1 ]]; then
  echo "Error: Exactly one command name required." >&2
  echo "Run 'command-exists.sh --help' for usage." >&2
  exit 1
fi

CMD="$1"
if [[ "$CMD" == -* ]]; then
  echo "Error: Unknown option: $CMD" >&2
  exit 1
fi

if command -v "$CMD" >/dev/null 2>&1; then
  echo "Command '$CMD' is available at $(command -v "$CMD")"
  exit 0
else
  echo "Command '$CMD' is NOT found in PATH"
  exit 1
fi
