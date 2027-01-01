#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: partition-overview.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays a read-only overview of block devices, partitions, filesystem
  types, labels, UUIDs, and mount points using lsblk or /proc/partitions.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Disk & Partition Overview ==="
echo ""
if command -v lsblk >/dev/null 2>&1; then
  lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS,UUID 2>/dev/null || lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT,UUID
elif [[ -r /proc/partitions ]]; then
  echo "(lsblk not installed; showing /proc/partitions)"
  cat /proc/partitions
else
  echo "No block device listing utility available."
fi
