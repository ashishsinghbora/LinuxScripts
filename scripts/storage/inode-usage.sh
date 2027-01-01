#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: inode-usage.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays inode usage for all mounted filesystems and warns if any exceed 90% usage.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

if ! command -v df >/dev/null 2>&1; then
  echo "Error: df command not found. Cannot display inode usage." >&2
  exit 1
fi

echo "Inode usage:"
df -iP

threshold=90
echo ""
while IFS= read -r line; do
  usage=$(awk '{print $5}' <<< "$line" | tr -d '%')
  mount_pt=$(awk '{for (i=6;i<=NF;i++) printf (i==6?"%s":" %s"), $i}' <<< "$line")
  if [[ "$usage" =~ ^[0-9]+$ ]] && (( usage >= threshold )); then
    echo "Warning: $mount_pt inode usage is ${usage}% (at or above ${threshold}%)"
  fi
done < <(df -iP | tail -n +2)
