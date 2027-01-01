#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: package-cache-analyzer.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  READ-ONLY analyzer reporting package manager cache sizes and safe cleanup
  commands across pacman, apt, dnf, zypper, and apk. Never deletes caches.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Package Manager Cache Analyzer (Read-Only) ==="
echo ""

found=0
report_cache() {
  local name="$1" path="$2" hint="$3"
  if [[ -d "$path" ]]; then
    found=1
    local sz cnt
    sz="$(du -sh "$path" 2>/dev/null | cut -f1 || echo unreadable)"
    cnt="$({ find "$path" -type f 2>/dev/null || true; } | wc -l | tr -d '[:space:]')"
    printf '  %-10s %s (%s files) at %s\n' "$name" "$sz" "$cnt" "$path"
    printf '             Cleanup hint: %s\n' "$hint"
  fi
}

if command -v pacman >/dev/null 2>&1; then report_cache "pacman" "/var/cache/pacman/pkg" "sudo paccache -r (safe) or sudo pacman -Sc"; fi
if command -v apt-get >/dev/null 2>&1 || command -v apt >/dev/null 2>&1; then report_cache "apt" "/var/cache/apt/archives" "sudo apt-get autoclean or sudo apt-get clean"; fi
if command -v dnf >/dev/null 2>&1; then report_cache "dnf" "/var/cache/dnf" "sudo dnf clean all"; fi
if command -v zypper >/dev/null 2>&1; then report_cache "zypper" "/var/cache/zypp" "sudo zypper clean"; fi
if command -v apk >/dev/null 2>&1; then report_cache "apk" "/var/cache/apk" "sudo apk cache clean"; fi

if (( found == 0 )); then
  echo "No supported package manager cache directories found."
fi
echo ""
echo "Note: Read-only report; no caches were modified."
