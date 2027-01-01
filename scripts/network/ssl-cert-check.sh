#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: ssl-cert-check.sh [options] <hostname>

Options:
  -h, --help       Show this help message and exit
  -p, --port NUM   TLS port to inspect (default: 443)
  -t, --timeout S  Connection timeout in seconds (default: 5)

Description:
  Read-only TLS certificate inspector displaying subject, issuer, SANs,
  validity dates, and days remaining via openssl.
EOF
  exit 0
}

PORT=443
TIMEOUT=5
HOST=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -p|--port)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[0-9]+$ ]] || (( ${2} < 1 || ${2} > 65535 )); then
        echo "Error: -p requires a valid port (1-65535)." >&2; exit 1
      fi
      PORT="$2"; shift ;;
    -t|--timeout)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -t requires a positive integer." >&2; exit 1
      fi
      TIMEOUT="$2"; shift ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$HOST" ]]; then
        HOST="$1"
      else
        echo "Error: Unexpected argument: $1" >&2; exit 1
      fi
      ;;
  esac
  shift
done

if [[ -z "$HOST" ]]; then
  echo "Error: Hostname is required." >&2
  echo "Run 'ssl-cert-check.sh --help' for usage." >&2
  exit 1
fi

if ! command -v openssl >/dev/null 2>&1; then
  echo "Error: 'openssl' is required but not installed." >&2
  exit 1
fi

fetch_cert() {
  if command -v timeout >/dev/null 2>&1; then
    echo | timeout "$TIMEOUT" openssl s_client -servername "$HOST" -connect "${HOST}:${PORT}" 2>/dev/null || true
  else
    echo | openssl s_client -servername "$HOST" -connect "${HOST}:${PORT}" 2>/dev/null || true
  fi
}

cert_pem="$(fetch_cert | openssl x509 2>/dev/null || true)"
if [[ -z "$cert_pem" ]]; then
  echo "Error: Could not retrieve TLS certificate from ${HOST}:${PORT}." >&2
  exit 1
fi

echo "=== TLS Certificate Info: ${HOST}:${PORT} ==="
echo ""
printf '%s\n' "$cert_pem" | openssl x509 -noout -subject -issuer -dates -ext subjectAltName 2>/dev/null \
  || printf '%s\n' "$cert_pem" | openssl x509 -noout -subject -issuer -dates

end_date="$(printf '%s\n' "$cert_pem" | openssl x509 -noout -enddate | cut -d= -f2-)"
if date -d "$end_date" +%s >/dev/null 2>&1; then
  end_epoch="$(date -d "$end_date" +%s)"
  now_epoch="$(date +%s)"
  days_left=$(( (end_epoch - now_epoch) / 86400 ))
  echo ""
  echo "Days remaining : $days_left"
  if (( days_left < 0 )); then
    echo "Status         : EXPIRED"
    exit 1
  elif (( days_left <= 14 )); then
    echo "Status         : EXPIRING SOON"
  else
    echo "Status         : VALID"
  fi
fi
