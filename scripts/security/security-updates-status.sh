#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: security-updates-status.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  READ-ONLY check for pending package and security updates across pacman,
  apt, dnf, zypper, and apk. Never installs or modifies packages.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Pending Updates & Security Patch Status (Read-Only) ==="
echo ""

if command -v checkupdates >/dev/null 2>&1; then
  echo "Detected Arch/Manjaro (checkupdates):"
  out="$(checkupdates 2>/dev/null || true)"
  if [[ -n "$out" ]]; then
    cnt="$(printf '%s\n' "$out" | wc -l | tr -d '[:space:]')"
    echo "  Pending updates: $cnt"
    printf '%s\n' "$out" | head -n 20 | sed 's/^/    /'
  else
    echo "  System appears up to date (or offline)."
  fi
elif command -v pacman >/dev/null 2>&1; then
  echo "Detected Arch/Manjaro (pacman):"
  out="$(pacman -Qu 2>/dev/null || true)"
  if [[ -n "$out" ]]; then
    echo "  Pending updates (local db):"
    printf '%s\n' "$out" | head -n 20 | sed 's/^/    /'
  else
    echo "  No pending updates in local sync db. (Install pacman-contrib for checkupdates.)"
  fi
elif command -v apt-get >/dev/null 2>&1; then
  echo "Detected Debian/Ubuntu (apt):"
  apt-get -s upgrade 2>/dev/null | grep -E '^(Inst |Conf |[0-9]+ upgraded)' | head -n 25 | sed 's/^/  /' || echo "  Run 'sudo apt update' to refresh package index."
elif command -v dnf >/dev/null 2>&1; then
  echo "Detected Fedora/RHEL (dnf):"
  dnf check-update --security 2>/dev/null | head -n 25 | sed 's/^/  /' || echo "  (Check complete; exit 100 means updates available.)"
elif command -v zypper >/dev/null 2>&1; then
  echo "Detected openSUSE (zypper):"
  zypper --non-interactive list-patches 2>/dev/null | head -n 25 | sed 's/^/  /' || true
elif command -v apk >/dev/null 2>&1; then
  echo "Detected Alpine Linux (apk):"
  apk version -l '<' 2>/dev/null | head -n 25 | sed 's/^/  /' || true
else
  echo "No supported package manager detected."
fi
echo ""
echo "Note: Strictly read-only; no package indexes or packages were modified."
