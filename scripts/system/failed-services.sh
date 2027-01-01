#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: failed-services.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Lists services that are in a failed or crashed state.
  Supports systemd (systemctl --failed) and OpenRC (rc-status --crashed).
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
  echo "Failed systemd services:"
  output="$(systemctl --failed --no-legend 2>/dev/null || true)"
  if [[ -n "$output" ]]; then
    printf '%s\n' "$output"
  else
    echo "  None (all systemd units healthy)."
  fi
elif command -v rc-status >/dev/null 2>&1; then
  echo "Crashed OpenRC services:"
  rc-status --crashed 2>/dev/null || echo "  None."
else
  echo "No supported init manager (systemd/OpenRC) is active on this system."
fi
