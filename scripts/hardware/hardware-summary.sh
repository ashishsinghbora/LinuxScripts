#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: hardware-summary.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays a summary of hardware information by invoking the individual
  hardware utility scripts (cpu, gpu, memory, usb, pci, battery).
  Read-only; does not modify the system.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

run_section() {
  local title="$1"
  local script="$2"
  echo "=== $title ==="
  if [[ -x "$SCRIPT_DIR/$script" ]]; then
    "$SCRIPT_DIR/$script" || true
  else
    echo "$script not found or not executable"
  fi
  echo ""
}

run_section "CPU Information" "cpu-info.sh"
run_section "GPU Information" "gpu-info.sh"
run_section "Memory Information" "memory-info.sh"
run_section "USB Devices" "usb-devices.sh"
run_section "PCI Devices" "pci-devices.sh"
run_section "Battery Information" "battery-info.sh"
