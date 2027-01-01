#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: internet-test.sh [options] [URL]

Options:
  -h, --help   Show this help message and exit
  -t <seconds> Timeout for the connection test (default: 5)

Description:
  Performs a basic Internet connectivity test by attempting to reach the
  provided URL (default: https://www.google.com) using curl or wget.
EOF
  exit 0
}

url="https://www.google.com"
url_set=false
timeout=5

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -t|--timeout)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      timeout="$2"
      shift
      ;;
    -*)
      echo "Error: Unknown option: $1" >&2
      exit 1
      ;;
    *)
      if $url_set; then
        echo "Error: Unexpected argument: $1" >&2
        exit 1
      fi
      url="$1"
      url_set=true
      ;;
  esac
  shift
done

if [[ ! "$timeout" =~ ^[1-9][0-9]*$ ]]; then
  echo "Error: Timeout must be a positive integer." >&2
  exit 1
fi

if command -v curl >/dev/null 2>&1; then
  echo "Testing connectivity to $url using curl..."
  if curl -s -o /dev/null -w "%{http_code}" --max-time "$timeout" -- "$url" | grep -q "^[23][0-9][0-9]$"; then
    echo "Internet connectivity OK (HTTP success)."
    exit 0
  else
    echo "Failed to reach $url (curl reported non-2xx/3xx)."
    exit 1
  fi
elif command -v wget >/dev/null 2>&1; then
  echo "Testing connectivity to $url using wget..."
  if wget -q --timeout="$timeout" --spider -- "$url"; then
    echo "Internet connectivity OK (wget succeeded)."
    exit 0
  else
    echo "Failed to reach $url (wget failed)."
    exit 1
  fi
else
  echo "Error: Neither curl nor wget is installed. Cannot perform Internet test." >&2
  exit 1
fi
