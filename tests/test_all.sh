#!/usr/bin/env bash
# Comprehensive test harness for LinuxScripts:
#   1. Syntax check (bash -n) for scripts/, bin/linux-toolbox, lib/, install.sh, tests/
#   2. ShellCheck (if installed)
#   3. Executable permission verification (no silent chmod mutation)
#   4. Strict --help and -h verification (must start with 'Usage:' and no literal $(basename)
#   5. Runs functional_test.sh and any tests/test_*.sh suites

set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: test_all.sh [options]

Options:
  -h, --help    Show this help message and exit

Description:
  Runs static checks (syntax, ShellCheck, permissions), strict --help/-h checks,
  and all functional/edge-case test suites in the repository.
EOF
  exit 0
}

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

ROOT_DIR="$(git rev-parse --show-toplevel)"
FAILED=0
CHECKED=0
SELF="$(realpath "$0")"

check_static() {
  local target="$1"
  CHECKED=$((CHECKED + 1))
  if ! bash -n "$target"; then
    echo "  ❌ Syntax error in $target"
    FAILED=$((FAILED + 1))
    return 1
  fi
  if command -v shellcheck >/dev/null 2>&1; then
    if ! shellcheck "$target"; then
      echo "  ❌ ShellCheck warnings/errors in $target"
      FAILED=$((FAILED + 1))
    fi
  fi
  return 0
}

echo "=== 1. Checking utility scripts ==="
while IFS= read -r script; do
  if [[ "$(realpath "$script")" == "$SELF" ]]; then
    continue
  fi
  echo "Testing $script"
  check_static "$script" || continue

  if [[ ! -x "$script" ]]; then
    echo "  ❌ Missing executable permission: $script"
    FAILED=$((FAILED + 1))
  fi

  for flag in -h --help; do
    out="$("$script" "$flag" 2>&1 || true)"
    if ! printf '%s\n' "$out" | grep -q '^Usage:'; then
      echo "  ❌ Help flag ($flag) did not print 'Usage:'"
      FAILED=$((FAILED + 1))
    elif printf '%s\n' "$out" | grep -q '\$(basename'; then
      echo "  ❌ Help flag ($flag) printed literal \$(basename ...)"
      FAILED=$((FAILED + 1))
    fi
  done
  echo "  ✅ Static & help checks complete"
done < <(find "$ROOT_DIR/scripts" -type f -name '*.sh' | sort)

echo ""
echo "=== 2. Checking launcher, libraries, installer, and tests ==="
for extra in "$ROOT_DIR/bin/linux-toolbox" "$ROOT_DIR/install.sh"; do
  if [[ -f "$extra" ]]; then
    echo "Checking $extra"
    check_static "$extra" || true
  fi
done
if [[ -d "$ROOT_DIR/lib" ]]; then
  while IFS= read -r libf; do
    echo "Checking $libf"
    check_static "$libf" || true
  done < <(find "$ROOT_DIR/lib" -type f -name '*.sh' | sort)
fi
while IFS= read -r tf; do
  if [[ "$(realpath "$tf")" == "$SELF" ]]; then
    continue
  fi
  echo "Checking $tf"
  check_static "$tf" || true
done < <(find "$ROOT_DIR/tests" -maxdepth 1 -type f -name '*.sh' | sort)

if [[ $FAILED -ne 0 ]]; then
  echo "$FAILED static/help test(s) failed (checked $CHECKED files)."
  exit 1
fi

echo ""
echo "=== 3. Running functional test suites ==="
if [[ -f "$ROOT_DIR/tests/functional_test.sh" ]]; then
  bash "$ROOT_DIR/tests/functional_test.sh"
fi

for extra_suite in "$ROOT_DIR"/tests/test_*.sh; do
  [[ -f "$extra_suite" ]] || continue
  if [[ "$(realpath "$extra_suite")" == "$SELF" ]]; then
    continue
  fi
  echo ""
  echo "Running $(basename "$extra_suite")..."
  bash "$extra_suite"
done

echo ""
echo "All tests passed successfully ($CHECKED files statically checked)."
exit 0
