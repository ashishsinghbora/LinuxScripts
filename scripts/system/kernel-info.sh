#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: kernel-info.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays kernel information including version, loaded modules,
  and kernel configuration preview (if /proc/config.gz is available).
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "Kernel version: $(uname -r)"

echo ""
echo "Loaded modules:"
if command -v lsmod >/dev/null 2>&1; then
  lsmod
elif [[ -r /proc/modules ]]; then
  echo "(showing first 20 modules from /proc/modules)"
  head -n 20 /proc/modules 2>/dev/null || true
else
  echo "Kernel module information not available."
fi

if [[ -r /proc/config.gz ]] && command -v zcat >/dev/null 2>&1; then
  echo ""
  echo "Kernel config (compressed, preview):"
  (zcat /proc/config.gz 2>/dev/null || true) | head -n 20 || true
else
  echo ""
  echo "Kernel config not available (no readable /proc/config.gz)."
fi
