#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: user-group-info.sh [options] [username]

Options:
  -h, --help   Show this help message and exit
  -a, --all    Include system accounts (UID < 1000)

Description:
  Displays current or specified user/group information, login-capable local
  accounts, and privileged group membership (sudo/wheel/admin/docker).
EOF
  exit 0
}

SHOW_ALL=false
TARGET_USER=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -a|--all) SHOW_ALL=true ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$TARGET_USER" ]]; then
        TARGET_USER="$1"
      else
        echo "Error: Unexpected argument: $1" >&2; exit 1
      fi
      ;;
  esac
  shift
done

if [[ -n "$TARGET_USER" ]]; then
  echo "=== User Info: $TARGET_USER ==="
  id "$TARGET_USER"
  if command -v getent >/dev/null 2>&1; then
    getent passwd "$TARGET_USER" || true
  else
    grep "^${TARGET_USER}:" /etc/passwd 2>/dev/null || true
  fi
  exit 0
fi

echo "=== Current User ==="
id
echo ""

echo "=== Privileged Groups ==="
for grp in sudo wheel admin docker libvirt; do
  if command -v getent >/dev/null 2>&1; then
    line="$(getent group "$grp" 2>/dev/null || true)"
  else
    line="$(grep "^${grp}:" /etc/group 2>/dev/null || true)"
  fi
  if [[ -n "$line" ]]; then
    members="$(awk -F: '{print $4}' <<< "$line")"
    printf '  %-10s : %s\n' "$grp" "${members:-<none>}"
  fi
done
echo ""

if $SHOW_ALL; then
  echo "=== All Accounts (/etc/passwd) ==="
  awk -F: '{printf "  %-20s UID=%-6s GID=%-6s Shell=%s\n", $1, $3, $4, $7}' /etc/passwd
else
  echo "=== Regular User Accounts (UID >= 1000) ==="
  awk -F: '$3 >= 1000 && $3 < 65534 {printf "  %-20s UID=%-6s GID=%-6s Home=%-22s Shell=%s\n", $1, $3, $4, $6, $7}' /etc/passwd
fi
