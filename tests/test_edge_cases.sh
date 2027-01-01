#!/usr/bin/env bash
# Edge-case, validation, missing-dependency, and safety checks.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

PASS=0
FAIL=0

assert_ok() {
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

assert_fail() {
  local desc="$1"
  shift
  if ! "$@" >/dev/null 2>&1; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc (expected failure)"
    FAIL=$((FAIL + 1))
  fi
}

echo "--- Edge-case & Security Regression Suite ---"

# Custom SSH config audit isolation (must not leak host drop-ins)
CUSTOM_SSHD="$TMP_DIR/sshd_config"
printf 'PermitRootLogin no\nMaxAuthTries 2\nClientAliveCountMax 1\n' > "$CUSTOM_SSHD"
assert_ok "ssh-hardening-check.sh accepts MaxAuthTries <= 4" \
  bash -c "'$ROOT_DIR/scripts/ssh/ssh-hardening-check.sh' -c '$CUSTOM_SSHD' | grep -q 'MaxAuthTries:.*PASS (2)'"

# Dash-prefixed pattern in log-inspect.sh
LOG_FILE="$TMP_DIR/app with spaces.log"
printf 'ok line\n-err-code 42\nend\n' > "$LOG_FILE"
assert_ok "log-inspect.sh handles spaces and dash-prefixed patterns" \
  bash -c "'$ROOT_DIR/scripts/maintenance/log-inspect.sh' -f '$LOG_FILE' -e '-err-code' | grep -q -- '-err-code 42'"
assert_fail "log-inspect.sh rejects invalid line count" \
  "$ROOT_DIR/scripts/maintenance/log-inspect.sh" -f "$LOG_FILE" -n abc

# Invalid port checks
assert_fail "listening-ports.sh rejects port > 65535" \
  "$ROOT_DIR/scripts/network/listening-ports.sh" -p 99999
assert_fail "port-check.sh rejects port > 65535" \
  "$ROOT_DIR/scripts/network/port-check.sh" 127.0.0.1 99999
assert_fail "dns-test.sh exits non-zero without hostname" \
  "$ROOT_DIR/scripts/network/dns-test.sh"

# find-large-files.sh missing dir & -n limit
assert_fail "find-large-files.sh fails on missing directory" \
  "$ROOT_DIR/scripts/storage/find-large-files.sh" -d "$TMP_DIR/does_not_exist"
assert_ok "find-large-files.sh supports -n limit" \
  bash -c "out=\"\$('$ROOT_DIR/scripts/storage/find-large-files.sh' -s 1c -d '$TMP_DIR' -n 1 | tail -n +2)\"; [[ \"\$(printf '%s\n' \"\$out\" | wc -l)\" -eq 1 ]]"

# Missing --help regressions
assert_ok "disk-usage.sh --help prints Usage" \
  bash -c "'$ROOT_DIR/scripts/storage/disk-usage.sh' --help | grep -q '^Usage:'"
assert_ok "command-exists.sh --help prints Usage" \
  bash -c "'$ROOT_DIR/scripts/developer/command-exists.sh' --help | grep -q '^Usage:'"

# Root forwarding wrapper safety
assert_ok "root cleanup-cache.sh forwards safely to scripts/" \
  bash -c "'$ROOT_DIR/cleanup-cache.sh' --help | grep -q '^Usage: cleanup-cache.sh'"

# Invalid flags return non-zero
assert_fail "inode-usage.sh rejects unknown flag" \
  "$ROOT_DIR/scripts/storage/inode-usage.sh" --bogus-flag
assert_fail "cpu-info.sh rejects unknown flag" \
  "$ROOT_DIR/scripts/hardware/cpu-info.sh" --bogus-flag
assert_fail "hardware-summary.sh rejects unknown flag" \
  "$ROOT_DIR/scripts/hardware/hardware-summary.sh" --bogus-flag
assert_fail "mount-info.sh rejects unknown flag" \
  "$ROOT_DIR/scripts/storage/mount-info.sh" --bogus-flag

# Spaces & Unicode in directory-size.sh
UNI_DIR="$TMP_DIR/my folder 日本語"
mkdir -p "$UNI_DIR"
printf 'content' > "$UNI_DIR/file.txt"
assert_ok "directory-size.sh handles spaces and Unicode" \
  "$ROOT_DIR/scripts/storage/directory-size.sh" -d "$UNI_DIR"

echo "Edge-case Results: $PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
