#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: permissions-audit.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  READ-ONLY audit of file permissions on sensitive system and user paths
  (/etc/passwd, /etc/shadow, /etc/group, /etc/gshadow, /etc/sudoers, ~/.ssh).
  Never modifies any permissions.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

get_mode() {
  if stat -c '%a' "$1" >/dev/null 2>&1; then
    stat -c '%a' "$1"
  else
    echo "unknown"
  fi
}

check_max_mode() {
  local path="$1" max_octal="$2"
  if [[ ! -e "$path" ]]; then
    printf '  [SKIP] %-32s (not present)\n' "$path"
    return 0
  fi
  local mode
  mode="$(get_mode "$path")"
  if [[ "$mode" =~ ^[0-7]+$ ]]; then
    if (( 8#$mode <= 8#$max_octal )); then
      printf '  [PASS] %-32s mode=%s (expected <= %s)\n' "$path" "$mode" "$max_octal"
    else
      printf '  [WARN] %-32s mode=%s (expected <= %s)\n' "$path" "$mode" "$max_octal"
    fi
  else
    printf '  [INFO] %-32s mode=%s\n' "$path" "$mode"
  fi
}

echo "=== Sensitive File Permissions Audit (Read-Only) ==="
echo ""
check_max_mode "/etc/passwd" "644"
check_max_mode "/etc/group" "644"
check_max_mode "/etc/shadow" "640"
check_max_mode "/etc/gshadow" "640"
check_max_mode "/etc/sudoers" "440"
check_max_mode "/etc/ssh/sshd_config" "644"

if [[ -d "${HOME:-}/.ssh" ]]; then
  echo ""
  echo "User SSH directory:"
  check_max_mode "$HOME/.ssh" "700"
  for key in "$HOME/.ssh"/id_*; do
    [[ -f "$key" && "$key" != *.pub && "$key" != *.bak_* ]] || continue
    check_max_mode "$key" "600"
  done
fi
echo ""
echo "Audit completed. No permissions were modified."
