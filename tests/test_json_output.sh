#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
PASS=0
FAIL=0

check_json() {
  local label="$1"
  local script="$2"
  shift 2
  local out
  out="$("$ROOT_DIR/$script" --json)"
  if command -v python3 >/dev/null 2>&1; then
    if python3 -c "import json,sys; d=json.loads(sys.stdin.read()); assert all(k in d for k in sys.argv[1:])" "$@" <<< "$out"; then
      echo "  PASS: $label"
      PASS=$((PASS + 1))
    else
      echo "  FAIL: $label"
      FAIL=$((FAIL + 1))
    fi
  elif [[ "$out" == "{"*"}" ]]; then
    echo "  PASS: $label (basic check)"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $label"
    FAIL=$((FAIL + 1))
  fi
}

echo "--- Testing --json output ---"
check_json "system-info.sh --json" "scripts/system/system-info.sh" hostname os kernel arch root_disk
check_json "network-info.sh --json" "scripts/network/network-info.sh" hostname interfaces dns_servers
check_json "disk-usage.sh --json" "scripts/storage/disk-usage.sh" filesystems
echo "JSON tests: $PASS passed, $FAIL failed"
[[ $FAIL -eq 0 ]]
