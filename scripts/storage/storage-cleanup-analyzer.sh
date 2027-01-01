#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: storage-cleanup-analyzer.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Read-only analyzer reporting reclaimable storage candidates:
  user cache, thumbnails, trash, systemd journal, package manager caches,
  and /var/tmp. Never deletes any files.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

report_dir() {
  local label="$1" path="$2"
  if [[ -d "$path" ]]; then
    local sz
    sz="$(du -sh "$path" 2>/dev/null | cut -f1 || echo "unreadable")"
    printf '  %-28s %-10s %s\n' "$label" "$sz" "$path"
  fi
}

echo "=== Storage Cleanup Analyzer (Read-Only) ==="
echo ""
printf '  %-28s %-10s %s\n' "LOCATION" "SIZE" "PATH"
report_dir "User cache" "${HOME:-}/.cache"
report_dir "Thumbnail cache" "${HOME:-}/.cache/thumbnails"
report_dir "User trash" "${HOME:-}/.local/share/Trash"
report_dir "System /var/tmp" "/var/tmp"
report_dir "Pacman pkg cache" "/var/cache/pacman/pkg"
report_dir "APT archives cache" "/var/cache/apt/archives"
report_dir "DNF cache" "/var/cache/dnf"
report_dir "Zypper cache" "/var/cache/zypp"
report_dir "APK cache" "/var/cache/apk"
report_dir "System logs" "/var/log"

if command -v journalctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
  echo ""
  echo "Systemd journal:"
  journalctl --disk-usage 2>/dev/null | sed 's/^/  /' || true
fi
echo ""
echo "Tip: Review candidates carefully before manually cleaning any directory."
