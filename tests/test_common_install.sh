#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

PASS=0
FAIL=0

check() {
  local desc="$1"
  shift
  if "$@"; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc"
    FAIL=$((FAIL + 1))
  fi
}

echo "--- Testing lib/common.sh ---"
# shellcheck source=../lib/common.sh
source "$ROOT_DIR/lib/common.sh"

check "ls_has_cmd finds bash" ls_has_cmd bash
check "ls_has_cmd rejects missing cmd" bash -c "source '$ROOT_DIR/lib/common.sh'; ! ls_has_cmd nonexistent_xyz_999"
check "ls_detect_distro returns non-empty" test -n "$(ls_detect_distro)"
check "ls_detect_pkg_manager returns value" test -n "$(ls_detect_pkg_manager)"
check "ls_detect_init returns value" test -n "$(ls_detect_init)"
check "ls_install_hint returns command" bash -c "source '$ROOT_DIR/lib/common.sh'; ls_install_hint curl | grep -q curl"

SIZE_FILE="$TMP_DIR/file with spaces.txt"
printf 'hello' > "$SIZE_FILE"
check "ls_file_size_bytes handles spaces" test "$(ls_file_size_bytes "$SIZE_FILE")" = "5"

echo "--- Testing install.sh ---"
PREFIX="$TMP_DIR/bin"
check "install.sh --help works" bash -c "'$ROOT_DIR/install.sh' --help | grep -q '^Usage:'"
check "install.sh --dry-run does not create target" bash -c "'$ROOT_DIR/install.sh' --prefix '$PREFIX' --dry-run >/dev/null && test ! -e '$PREFIX/linux-toolbox'"
check "install.sh installs symlink" bash -c "'$ROOT_DIR/install.sh' --prefix '$PREFIX' >/dev/null && test -L '$PREFIX/linux-toolbox'"
check "install.sh idempotent re-run" bash -c "'$ROOT_DIR/install.sh' --prefix '$PREFIX' >/dev/null"
check "install.sh uninstalls symlink" bash -c "'$ROOT_DIR/install.sh' --prefix '$PREFIX' --uninstall >/dev/null && test ! -e '$PREFIX/linux-toolbox'"

mkdir -p "$PREFIX"
echo "unrelated" > "$PREFIX/linux-toolbox"
check "install.sh refuses overwrite without --force" bash -c "! '$ROOT_DIR/install.sh' --prefix '$PREFIX' >/dev/null 2>&1"
check "install.sh refuses uninstalling unrelated file" bash -c "! '$ROOT_DIR/install.sh' --prefix '$PREFIX' --uninstall >/dev/null 2>&1"
check "install.sh replaces with --force --yes" bash -c "'$ROOT_DIR/install.sh' --prefix '$PREFIX' --force --yes >/dev/null && test -L '$PREFIX/linux-toolbox'"

echo "Results: $PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
