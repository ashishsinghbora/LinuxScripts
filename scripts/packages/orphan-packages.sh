#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: orphan-packages.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  READ-ONLY finder listing orphaned or unneeded dependency packages across
  pacman, apt, dnf, zypper, and apk. Never removes any packages.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Orphan / Unneeded Packages (Read-Only) ==="
echo ""

if command -v pacman >/dev/null 2>&1; then
  echo "Detected Arch/Manjaro (pacman):"
  out="$(pacman -Qdtq 2>/dev/null || true)"
  if [[ -n "$out" ]]; then
    cnt="$(printf '%s\n' "$out" | wc -l | tr -d '[:space:]')"
    echo "  Found $cnt orphan package(s):"
    printf '%s\n' "$out" | sed 's/^/    /'
    echo "  Cleanup hint: sudo pacman -Rns \$(pacman -Qdtq)"
  else
    echo "  No orphan packages found."
  fi
elif command -v apt-get >/dev/null 2>&1; then
  echo "Detected Debian/Ubuntu (apt):"
  apt-get -s autoremove 2>/dev/null | grep -E '^(Remv |[0-9]+ upgraded)' | sed 's/^/  /' || echo "  No removable packages reported."
  echo "  Cleanup hint: sudo apt autoremove"
elif command -v dnf >/dev/null 2>&1; then
  echo "Detected Fedora/RHEL (dnf):"
  if dnf repoquery --unneeded 2>/dev/null | head -n 40 | grep -q .; then
    dnf repoquery --unneeded 2>/dev/null | head -n 40 | sed 's/^/  /'
    echo "  Cleanup hint: sudo dnf autoremove"
  else
    echo "  No unneeded packages found (or repoquery unavailable)."
  fi
elif command -v zypper >/dev/null 2>&1; then
  echo "Detected openSUSE (zypper):"
  zypper --non-interactive packages --unneeded 2>/dev/null | sed 's/^/  /' || echo "  No unneeded packages reported."
elif command -v apk >/dev/null 2>&1; then
  echo "Detected Alpine Linux (apk):"
  echo "  apk tracks dependencies via /etc/apk/world; review manually before removing packages."
else
  echo "No supported package manager detected."
fi
echo ""
echo "Note: Read-only check; no packages were removed."
