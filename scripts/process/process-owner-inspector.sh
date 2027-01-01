#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: process-owner-inspector.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Aggregates running process counts, CPU%, and memory% grouped by process owner.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

if ! command -v ps >/dev/null 2>&1; then
  echo "Error: 'ps' command not found." >&2
  exit 1
fi

echo "=== Process Ownership Summary ==="
echo ""
printf '  %-18s %8s %8s %8s\n' "USER" "PROCS" "%CPU" "%MEM"
ps -eo user,%cpu,%mem 2>/dev/null | awk '
  NR > 1 {
    cnt[$1]++
    cpu[$1] += $2
    mem[$1] += $3
  }
  END {
    for (u in cnt) {
      printf "  %-18s %8d %8.1f %8.1f\n", u, cnt[u], cpu[u], mem[u]
    }
  }
' | sort -k2 -rn
