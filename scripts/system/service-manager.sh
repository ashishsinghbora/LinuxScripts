#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: service-manager.sh [options] [service_name]

Options:
  -h, --help          Show this help message and exit
  --status            Show status of service (default action)
  --start             Start service (requires confirmation / --dry-run)
  --stop              Stop service (requires confirmation / --dry-run)
  --restart           Restart service (requires confirmation / --dry-run)
  -n, --dry-run       Show command without executing state-changing actions
  -y, --yes           Skip confirmation prompt for state-changing actions

Description:
  Read-only by default. Lists active/failed services when called without a
  service name, or inspects a specific service. Supports systemd and OpenRC.
EOF
  exit 0
}

ACTION="list"
SERVICE=""
DRY_RUN=false
AUTOYES=false

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    --status) ACTION="status" ;;
    --start) ACTION="start" ;;
    --stop) ACTION="stop" ;;
    --restart) ACTION="restart" ;;
    -n|--dry-run) DRY_RUN=true ;;
    -y|--yes) AUTOYES=true ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$SERVICE" ]]; then
        SERVICE="$1"
        if [[ "$ACTION" == "list" ]]; then ACTION="status"; fi
      else
        echo "Error: Unexpected argument: $1" >&2; exit 1
      fi
      ;;
  esac
  shift
done

run_priv() {
  if $DRY_RUN; then
    echo "[DRY RUN] $*"
  elif [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    echo "Error: Root privileges or 'sudo' required for: $*" >&2
    exit 1
  fi
}

INIT="none"
if [[ -d /run/systemd/system ]] && command -v systemctl >/dev/null 2>&1; then
  INIT="systemd"
elif command -v rc-service >/dev/null 2>&1; then
  INIT="openrc"
fi

if [[ "$INIT" == "none" ]]; then
  echo "No supported init manager (systemd/OpenRC) is active on this system."
  exit 0
fi

if [[ "$ACTION" == "list" ]]; then
  echo "=== Services Overview ($INIT) ==="
  if [[ "$INIT" == "systemd" ]]; then
    echo "Failed units:"
    systemctl --failed --no-legend 2>/dev/null || echo "  None"
    echo ""
    echo "Running services (top 25):"
    systemctl list-units --type=service --state=running --no-legend 2>/dev/null | head -n 25 || true
  else
    rc-status 2>/dev/null || true
  fi
  exit 0
fi

if [[ -z "$SERVICE" ]]; then
  echo "Error: Service name required for --$ACTION." >&2
  exit 1
fi

if [[ "$ACTION" == "status" ]]; then
  if [[ "$INIT" == "systemd" ]]; then
    systemctl status --no-pager -- "$SERVICE"
  else
    rc-service "$SERVICE" status
  fi
  exit 0
fi

if ! $DRY_RUN && ! $AUTOYES; then
  read -r -p "Run '$ACTION' on service '$SERVICE' ($INIT)? [y/N] " resp
  case "$resp" in
    y|Y|yes|YES) ;;
    *) echo "Aborted."; exit 0 ;;
  esac
fi

if [[ "$INIT" == "systemd" ]]; then
  run_priv systemctl "$ACTION" -- "$SERVICE"
else
  run_priv rc-service "$SERVICE" "$ACTION"
fi
