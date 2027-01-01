#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: ping-test.sh [options] [host]

Options:
  -h, --help   Show this help message and exit
  -c <count>   Number of ping packets to send (default: 4)

Description:
  Performs an ICMP ping test to the specified host (default: 8.8.8.8).
EOF
  exit 0
}

count=4
host="8.8.8.8"
host_set=false

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -c|--count)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      count="$2"
      shift
      ;;
    -*)
      echo "Error: Unknown option: $1" >&2
      exit 1
      ;;
    *)
      if $host_set; then
        echo "Error: Unexpected argument: $1" >&2
        exit 1
      fi
      host="$1"
      host_set=true
      ;;
  esac
  shift
done

if [[ ! "$count" =~ ^[1-9][0-9]*$ ]]; then
  echo "Error: Count must be a positive integer." >&2
  exit 1
fi

if ! command -v ping >/dev/null 2>&1; then
  echo "Error: ping command not found. Install iputils-ping or equivalent." >&2
  exit 1
fi

echo "Pinging $host with $count packet(s)..."
if ping -c "$count" -- "$host"; then
  echo "Ping succeeded."
else
  echo "Ping failed."
  exit 1
fi
