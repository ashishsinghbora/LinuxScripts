#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: dns-test.sh [options] <hostname>

Options:
  -h, --help   Show this help message and exit
  -c <count>   Number of DNS result lines to display (default: 1)

Description:
  Performs a DNS lookup for the given hostname using dig, nslookup,
  or getent hosts as a fallback.
EOF
  exit 0
}

count=1
hostname=""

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
      if [[ -z "$hostname" ]]; then
        hostname="$1"
      else
        echo "Error: Unexpected argument: $1" >&2
        exit 1
      fi
      ;;
  esac
  shift
done

if [[ ! "$count" =~ ^[1-9][0-9]*$ ]]; then
  echo "Error: Count must be a positive integer." >&2
  exit 1
fi

if [[ -z "$hostname" ]]; then
  echo "Error: hostname is required." >&2
  echo "Run 'dns-test.sh --help' for usage." >&2
  exit 1
fi

if command -v dig >/dev/null 2>&1; then
  echo "Using dig for DNS lookup..."
  dig +short -- "$hostname" | head -n "$count"
elif command -v nslookup >/dev/null 2>&1; then
  echo "Using nslookup for DNS lookup..."
  nslookup -- "$hostname" | awk '/^Address: / {print $2}' | head -n "$count"
elif command -v getent >/dev/null 2>&1; then
  echo "Using getent for DNS lookup..."
  getent hosts "$hostname" | awk '{print $1}' | head -n "$count"
else
  echo "Error: Neither dig, nslookup, nor getent is installed." >&2
  exit 1
fi
