#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: port-check.sh [options] <host> <port>

Check if a TCP port is open on a host.

Options:
  -h, --help   Show this help message and exit
  -t <seconds> Connection timeout in seconds (default: 2)
EOF
  exit 0
}

TIMEOUT=2
POSITIONAL=()

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -t|--timeout)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      TIMEOUT="$2"
      shift
      ;;
    -*)
      echo "Error: Unknown option: $1" >&2
      exit 1
      ;;
    *)
      POSITIONAL+=("$1")
      ;;
  esac
  shift
done

if [[ ${#POSITIONAL[@]} -ne 2 ]]; then
  echo "Error: HOST and PORT required." >&2
  echo "Run 'port-check.sh --help' for usage." >&2
  exit 1
fi

if [[ ! "$TIMEOUT" =~ ^[1-9][0-9]*$ ]]; then
  echo "Error: Timeout must be a positive integer." >&2
  exit 1
fi

HOST="${POSITIONAL[0]}"
PORT="${POSITIONAL[1]}"

if [[ ! "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1 || PORT > 65535 )); then
  echo "Error: Invalid port '$PORT'. Expected 1-65535." >&2
  exit 1
fi

if command -v nc >/dev/null 2>&1; then
  if nc -z -w "$TIMEOUT" "$HOST" "$PORT" >/dev/null 2>&1; then
    echo "Port $PORT on $HOST is OPEN"
    exit 0
  else
    echo "Port $PORT on $HOST is CLOSED or filtered"
    exit 1
  fi
elif command -v timeout >/dev/null 2>&1; then
  if timeout "$TIMEOUT" bash -c "exec 3<>/dev/tcp/\"\$1\"/\"\$2\"" _ "$HOST" "$PORT" 2>/dev/null; then
    echo "Port $PORT on $HOST is OPEN"
    exit 0
  else
    echo "Port $PORT on $HOST is CLOSED or filtered"
    exit 1
  fi
else
  echo "Error: Neither 'nc' nor 'timeout' is available to test TCP connectivity." >&2
  exit 1
fi
