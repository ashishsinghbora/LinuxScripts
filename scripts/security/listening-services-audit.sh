#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: listening-services-audit.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  READ-ONLY security overview of listening TCP/UDP sockets, highlighting
  services bound to all interfaces (0.0.0.0, ::, *) vs loopback-only.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Listening Services Exposure Audit (Read-Only) ==="
echo ""

declare -a CMD=()
if command -v ss >/dev/null 2>&1; then
  CMD=(ss -tulnp)
elif command -v netstat >/dev/null 2>&1; then
  CMD=(netstat -tulnp)
else
  echo "Error: Neither ss nor netstat is available." >&2
  exit 1
fi

out="$("${CMD[@]}" 2>/dev/null || true)"
if [[ -z "$out" ]]; then
  echo "No listening socket information returned."
  exit 0
fi

echo "--- Externally Exposed Listeners (0.0.0.0 / :: / *) ---"
exposed="$(printf '%s\n' "$out" | awk 'NR>1 && ($5 ~ /^(0\.0\.0\.0|\[::\]|\*|::):/ || $4 ~ /^(0\.0\.0\.0|\[::\]|\*|::):/) {print "  " $0}' || true)"
if [[ -n "$exposed" ]]; then
  printf '%s\n' "$exposed"
else
  echo "  None detected."
fi

echo ""
echo "--- Loopback-Only Listeners (127.0.0.0/8 / ::1) ---"
local_only="$(printf '%s\n' "$out" | awk 'NR>1 && ($5 ~ /(127\.0\.0\.|\[::1\]|::1):/ || $4 ~ /(127\.0\.0\.|\[::1\]|::1):/) {print "  " $0}' || true)"
if [[ -n "$local_only" ]]; then
  printf '%s\n' "$local_only"
else
  echo "  None detected."
fi
echo ""
echo "Note: Process names require running as the owning user or root."
