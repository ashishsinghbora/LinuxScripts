#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: filesystem-info.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays filesystem usage information, including size, type, and mount options.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "Filesystem size and type (human readable):"
if command -v df >/dev/null 2>&1; then
  if df -Th >/dev/null 2>&1; then
    df -Th
  else
    df -h
  fi
else
  echo "df command not found."
fi

echo ""
echo "Mount points and options:"
if command -v mount >/dev/null 2>&1; then
  if command -v column >/dev/null 2>&1; then
    mount | column -t
  else
    mount
  fi
else
  echo "mount command not found."
fi

if command -v tune2fs >/dev/null 2>&1 && df -TP >/dev/null 2>&1; then
  echo ""
  echo "Extended ext* filesystem info:"
  while IFS= read -r line; do
    dev=$(awk '{print $1}' <<< "$line")
    fstype=$(awk '{print $2}' <<< "$line")
    if [[ "$fstype" == ext* ]]; then
      echo "--- $dev ($fstype) ---"
      (tune2fs -l "$dev" 2>/dev/null || true) | grep -E 'Filesystem state|Block count|Free blocks|Inode count|Free inodes' || true
    fi
  done < <(df -TP 2>/dev/null | tail -n +2 || true)
else
  echo ""
  echo "For detailed ext* info, install e2fsprogs (tune2fs)."
fi
