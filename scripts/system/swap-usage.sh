#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: swap-usage.sh [options]

Options:
  -h, --help         Show this help message and exit
  -n, --limit NUM    Number of top swap-using processes to show (default: 10)

Description:
  Read-only swap inspector displaying active swap devices (/proc/swaps),
  vm.swappiness, total/used swap, and top swap-consuming processes via VmSwap.
EOF
  exit 0
}

LIMIT=10

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -n|--limit)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -n requires a positive integer." >&2; exit 1
      fi
      LIMIT="$2"; shift ;;
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

echo "=== Swap Usage Inspector (Read-Only) ==="
echo ""

if [[ -r /proc/sys/vm/swappiness ]]; then
  echo "vm.swappiness : $(< /proc/sys/vm/swappiness)"
fi

if [[ -r /proc/meminfo ]]; then
  awk '
    /^SwapTotal:/ { st = $2 }
    /^SwapFree:/  { sf = $2 }
    END {
      if (st <= 0) {
        print "Swap total    : disabled (0 MiB)"
      } else {
        su = st - sf
        printf "Swap total    : %.1f MiB used / %.1f MiB total (%.1f%%)\n", su/1024, st/1024, su*100/st
      }
    }
  ' /proc/meminfo
fi

echo ""
echo "--- Active swap devices (/proc/swaps) ---"
if [[ -r /proc/swaps ]]; then
  cat /proc/swaps
else
  echo "  /proc/swaps not readable."
fi

echo ""
echo "--- Top $LIMIT swap-using processes ---"
rows=""
for st_file in /proc/[0-9]*/status; do
  [[ -r "$st_file" ]] || continue
  line="$(awk '
    /^Pid:/    { pid = $2 }
    /^Name:/   { name = $2 }
    /^VmSwap:/ { kb = $2 }
    END { if (kb > 0) printf "%d\t%s\t%s\n", kb, pid, name }
  ' "$st_file" 2>/dev/null || true)"
  if [[ -n "$line" ]]; then
    rows+="$line"$'\n'
  fi
done

if [[ -n "$rows" ]]; then
  printf '  %-12s %-8s %s\n' "SWAP_KB" "PID" "PROCESS"
  printf '%s' "$rows" | sort -rn | head -n "$LIMIT" | awk -F'\t' '{printf "  %-12s %-8s %s\n", $1, $2, $3}'
else
  echo "  No accessible processes currently using swap."
fi
