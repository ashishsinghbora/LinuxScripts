#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: traceroute-diag.sh [options] [host]

Options:
  -h, --help      Show this help message and exit
  -m, --max-hops  Maximum number of hops (default: 20)

Description:
  Runs route path diagnostics using traceroute, tracepath, or mtr (report
  mode) depending on what is installed. Default target: 1.1.1.1.
EOF
  exit 0
}

TARGET="1.1.1.1"
MAX_HOPS=20
TARGET_SET=false

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -m|--max-hops)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -m requires a positive integer." >&2; exit 1
      fi
      MAX_HOPS="$2"; shift ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if $TARGET_SET; then
        echo "Error: Unexpected argument: $1" >&2; exit 1
      fi
      TARGET="$1"; TARGET_SET=true ;;
  esac
  shift
done

if command -v traceroute >/dev/null 2>&1; then
  traceroute -m "$MAX_HOPS" -- "$TARGET"
elif command -v tracepath >/dev/null 2>&1; then
  tracepath -m "$MAX_HOPS" "$TARGET"
elif command -v mtr >/dev/null 2>&1; then
  mtr --report --report-cycles 3 --max-ttl "$MAX_HOPS" "$TARGET"
else
  echo "Error: None of traceroute, tracepath, or mtr is installed." >&2
  exit 1
fi
