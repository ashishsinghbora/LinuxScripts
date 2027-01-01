#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: listening-ports.sh [options] [port]

Options:
  -h, --help   Show this help message and exit
  -p <port>    Specify a port number (1-65535) to filter results

Description:
  Lists TCP and UDP ports that are currently listening on the system.
  Uses ss if available, falling back to netstat.
EOF
  exit 0
}

filter_port=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -p|--port)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      filter_port="$2"
      shift
      ;;
    -*)
      echo "Error: Unknown option: $1" >&2
      exit 1
      ;;
    *)
      if [[ -z "$filter_port" && "$1" =~ ^[0-9]+$ ]]; then
        filter_port="$1"
      else
        echo "Error: Unknown argument: $1" >&2
        exit 1
      fi
      ;;
  esac
  shift
done

if [[ -n "$filter_port" ]]; then
  if [[ ! "$filter_port" =~ ^[0-9]+$ ]] || (( filter_port < 1 || filter_port > 65535 )); then
    echo "Error: Invalid port '$filter_port'. Expected 1-65535." >&2
    exit 1
  fi
fi

declare -a CMD=()
if command -v ss >/dev/null 2>&1; then
  CMD=(ss -tuln)
elif command -v netstat >/dev/null 2>&1; then
  CMD=(netstat -tuln)
else
  echo "Error: Neither ss nor netstat is available to list listening ports." >&2
  exit 1
fi

if [[ -n "$filter_port" ]]; then
  "${CMD[@]}" | awk -v port="$filter_port" 'NR == 1 { print; next } $0 ~ (":" port "([^0-9]|$)") { print }'
else
  "${CMD[@]}"
fi
