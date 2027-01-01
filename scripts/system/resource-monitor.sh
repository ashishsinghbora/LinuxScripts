#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: resource-monitor.sh [options]

Options:
  -h, --help        Show this help message and exit
  -n, --count NUM   Number of snapshots to print (default: 1)
  -i, --interval S  Seconds between snapshots (default: 1)

Description:
  Displays live or snapshot CPU, memory, swap, load average, disk usage,
  and top processes using standard /proc interfaces and core utilities.
EOF
  exit 0
}

COUNT=1
INTERVAL=1

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -n|--count)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -n requires a positive integer." >&2; exit 1
      fi
      COUNT="$2"; shift ;;
    -i|--interval)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -i requires a positive integer." >&2; exit 1
      fi
      INTERVAL="$2"; shift ;;
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

sample_cpu() {
  [[ -r /proc/stat ]] || { echo "N/A"; return 0; }
  local u1 n1 s1 i1 w1 q1 sq1 st1 u2 n2 s2 i2 w2 q2 sq2 st2
  read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat
  sleep 0.2
  read -r _ u2 n2 s2 i2 w2 q2 sq2 st2 _ < /proc/stat
  awk -v a="$u1 $n1 $s1 $i1 $w1 $q1 $sq1 $st1" -v b="$u2 $n2 $s2 $i2 $w2 $q2 $sq2 $st2" 'BEGIN {
    split(a, x); split(b, y)
    t1=0; t2=0
    for (k=1; k<=8; k++) { t1+=x[k]; t2+=y[k] }
    dt=t2-t1; di=(y[4]+y[5])-(x[4]+x[5])
    if (dt<=0) print "0.0%"; else printf "%.1f%%", (dt-di)*100/dt
  }'
}

for ((iter = 1; iter <= COUNT; iter++)); do
  echo "=== Resource Snapshot $iter/$COUNT ($(date '+%Y-%m-%d %H:%M:%S')) ==="
  echo "CPU Usage   : $(sample_cpu)"
  if [[ -r /proc/loadavg ]]; then
    echo "Load Avg    : $(awk '{print $1, $2, $3}' /proc/loadavg)"
  fi
  if [[ -r /proc/meminfo ]]; then
    awk '
      /^MemTotal:/     {mt=$2}
      /^MemAvailable:/ {ma=$2}
      /^MemFree:/      {mf=$2}
      /^SwapTotal:/    {st=$2}
      /^SwapFree:/     {sf=$2}
      END {
        if (ma == 0) ma = mf
        mu = mt - ma
        printf "Memory      : %.2f / %.2f GiB (%.1f%%)\n", mu/1048576, mt/1048576, (mt>0?mu*100/mt:0)
        if (st > 0) {
          su = st - sf
          printf "Swap        : %.2f / %.2f GiB (%.1f%%)\n", su/1048576, st/1048576, su*100/st
        } else {
          print "Swap        : disabled"
        }
      }
    ' /proc/meminfo
  fi
  if command -v df >/dev/null 2>&1; then
    df -Ph / 2>/dev/null | awk 'NR==2 {printf "Root Disk   : %s / %s (%s)\n", $3, $2, $5}'
  fi
  if command -v ps >/dev/null 2>&1; then
    echo "Top CPU:"
    (ps -eo pid,comm,%cpu,%mem --sort=-%cpu 2>/dev/null || true) | head -n 6 | sed 's/^/  /'
  fi
  if (( iter < COUNT )); then
    echo ""
    sleep "$INTERVAL"
  fi
done
