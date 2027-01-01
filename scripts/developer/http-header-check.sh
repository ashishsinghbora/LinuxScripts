#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: http-header-check.sh [options] <url>

Options:
  -h, --help       Show this help message and exit
  -t, --timeout S  Request timeout in seconds (default: 5)

Description:
  Read-only HTTP response and security header inspector using curl.
  Prints response status/headers and checks common security headers
  (HSTS, CSP, X-Content-Type-Options, X-Frame-Options, Referrer-Policy).
EOF
  exit 0
}

TIMEOUT=5
URL=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -t|--timeout)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -t requires a positive integer." >&2; exit 1
      fi
      TIMEOUT="$2"; shift ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$URL" ]]; then
        URL="$1"
      else
        echo "Error: Unexpected argument: $1" >&2; exit 1
      fi
      ;;
  esac
  shift
done

if [[ -z "$URL" ]]; then
  echo "Error: URL is required." >&2
  echo "Run 'http-header-check.sh --help' for usage." >&2
  exit 1
fi

if [[ ! "$URL" =~ ^https?:// ]]; then
  echo "Error: URL must start with http:// or https://." >&2
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "Error: 'curl' is required but not installed." >&2
  exit 1
fi

headers="$(curl -sSL -D - -o /dev/null --max-time "$TIMEOUT" -- "$URL" 2>/dev/null | tr -d '\r' || true)"
if [[ -z "$headers" ]]; then
  echo "Error: No response received from $URL." >&2
  exit 1
fi

echo "=== HTTP Headers: $URL ==="
echo ""
printf '%s\n' "$headers"
echo ""
echo "--- Security Header Audit ---"
for hdr in "strict-transport-security" "content-security-policy" "x-content-type-options" "x-frame-options" "referrer-policy"; do
  val="$(printf '%s\n' "$headers" | awk -F: -v h="$hdr" 'tolower($1)==h {sub(/^[ \t]+/,"",$2); print $2}' | tail -n 1 || true)"
  if [[ -n "$val" ]]; then
    printf '  [PASS] %-28s %s\n' "$hdr" "${val:0:60}"
  else
    printf '  [WARN] %-28s missing\n' "$hdr"
  fi
done
