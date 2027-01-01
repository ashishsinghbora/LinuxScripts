#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: port-conflict-detector.sh [options] [port...]

Options:
  -h, --help   Show this help message and exit

Description:
  Checks whether specified TCP/UDP ports (or a default set of common dev
  ports: 3000 3001 4000 5000 5173 5432 6379 8000 8080 8443 9000) are already
  bound on the local machine.
EOF
  exit 0
}

declare -a PORTS=()

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ ! "$1" =~ ^[0-9]+$ ]] || (( $1 < 1 || $1 > 65535 )); then
        echo "Error: Invalid port '$1'. Expected 1-65535." >&2; exit 1
      fi
      PORTS+=("$1") ;;
  esac
  shift
done

if [[ ${#PORTS[@]} -eq 0 ]]; then
  PORTS=(3000 3001 4000 5000 5173 5432 6379 8000 8080 8443 9000)
fi

declare -a CMD=()
if command -v ss >/dev/null 2>&1; then
  CMD=(ss -tulnp)
elif command -v netstat >/dev/null 2>&1; then
  CMD=(netstat -tulnp)
else
  echo "Error: Neither ss nor netstat is available." >&2
  exit 1
fi

listeners="$("${CMD[@]}" 2>/dev/null || true)"

echo "=== Dev Port Conflict Detector ==="
echo ""
conflicts=0
for port in "${PORTS[@]}"; do
  match="$(printf '%s\n' "$listeners" | awk -v p="$port" 'NR>1 && $0 ~ (":" p "([^0-9]|$)") {print; exit}' || true)"
  if [[ -n "$match" ]]; then
    printf '  [IN USE] %-6s %s\n' "$port" "$match"
    conflicts=$((conflicts + 1))
  else
    printf '  [FREE]   %-6s\n' "$port"
  fi
done
echo ""
echo "Conflicts found: $conflicts / ${#PORTS[@]} checked port(s)."
