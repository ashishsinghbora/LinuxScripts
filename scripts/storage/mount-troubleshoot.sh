#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: mount-troubleshoot.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Read-only mount diagnostics: inspects /etc/fstab syntax (findmnt --verify
  when available), detects read-only mounted filesystems, and flags filesystems
  above 90% disk usage.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Filesystem Mount Troubleshooting ==="
echo ""

echo "--- /etc/fstab check ---"
if [[ -r /etc/fstab ]]; then
  if command -v findmnt >/dev/null 2>&1; then
    findmnt --verify --verbose 2>&1 || true
  else
    echo "  findmnt not installed; showing active /etc/fstab entries:"
    grep -vE '^[[:space:]]*(#|$)' /etc/fstab | sed 's/^/  /' || echo "  (empty)"
  fi
else
  echo "  /etc/fstab not present or unreadable."
fi
echo ""

echo "--- Read-only mounts ---"
if [[ -r /proc/mounts ]]; then
  ro_mounts="$(awk '$4 ~ /(^|,)ro(,|$)/ && $3 !~ /^(squashfs|tmpfs|devtmpfs|proc|sysfs|cgroup|cgroup2|nsfs|tracefs|securityfs)$/ {print "  " $1, "->", $2, "(" $3 ")"}' /proc/mounts || true)"
  if [[ -n "$ro_mounts" ]]; then
    printf '%s\n' "$ro_mounts"
  else
    echo "  None detected (excluding virtual/squashfs mounts)."
  fi
fi
echo ""

echo "--- High disk usage warnings (>= 90%) ---"
if command -v df >/dev/null 2>&1; then
  warns="$(df -P 2>/dev/null | awk 'NR>1 {gsub(/%/,"",$5); if ($5 ~ /^[0-9]+$/ && $5 >= 90) printf "  [WARN] %s is %s%% full (%s)\n", $6, $5, $1}' || true)"
  if [[ -n "$warns" ]]; then
    printf '%s\n' "$warns"
  else
    echo "  All mounted filesystems below 90%."
  fi
fi
