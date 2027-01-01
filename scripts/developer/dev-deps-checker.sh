#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: dev-deps-checker.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Checks availability and versions of common development tools (git, compilers,
  Python, Node, Go, Rust, Docker, make, cmake, jq, shellcheck).
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

check_tool() {
  local tool="$1"
  shift
  if command -v "$tool" >/dev/null 2>&1; then
    local ver=""
    ver="$("$@" 2>&1 | head -n 1 || true)"
    printf '  [OK]      %-14s %s\n' "$tool" "${ver:0:60}"
  else
    printf '  [MISSING] %-14s\n' "$tool"
  fi
}

echo "=== Development Dependencies Check ==="
echo ""
check_tool git        git --version
check_tool bash       bash --version
check_tool shellcheck shellcheck --version
check_tool make       make --version
check_tool cmake      cmake --version
check_tool gcc        gcc --version
check_tool clang      clang --version
check_tool python3    python3 --version
check_tool pip3       pip3 --version
check_tool node       node --version
check_tool npm        npm --version
check_tool go         go version
check_tool rustc      rustc --version
check_tool cargo      cargo --version
check_tool docker     docker --version
check_tool jq         jq --version
check_tool curl       curl --version
