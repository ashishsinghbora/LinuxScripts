#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: sensors-temp.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays CPU, GPU, NVMe, and thermal zone temperatures using lm-sensors
  when installed, falling back to /sys/class/thermal and /sys/class/hwmon.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== System Temperatures (Read-Only) ==="
echo ""

if command -v sensors >/dev/null 2>&1; then
  sensors 2>/dev/null || true
  exit 0
fi

found=0
if [[ -d /sys/class/thermal ]]; then
  for z in /sys/class/thermal/thermal_zone*; do
    [[ -d "$z" && -r "$z/temp" ]] || continue
    ztype="$(cat "$z/type" 2>/dev/null || basename "$z")"
    raw="$(cat "$z/temp" 2>/dev/null || echo 0)"
    if [[ "$raw" =~ ^-?[0-9]+$ ]]; then
      temp_c="$(awk -v t="$raw" 'BEGIN { printf "%.1f C", t/1000 }')"
      printf '  %-24s %s\n' "$ztype" "$temp_c"
      found=1
    fi
  done
fi

if [[ -d /sys/class/hwmon ]]; then
  for h in /sys/class/hwmon/hwmon*; do
    [[ -d "$h" ]] || continue
    chip="$(cat "$h/name" 2>/dev/null || basename "$h")"
    for inp in "$h"/temp*_input; do
      [[ -r "$inp" ]] || continue
      lbl_file="${inp%_input}_label"
      lbl="$(cat "$lbl_file" 2>/dev/null || basename "$inp" _input)"
      raw="$(cat "$inp" 2>/dev/null || echo 0)"
      if [[ "$raw" =~ ^-?[0-9]+$ ]]; then
        temp_c="$(awk -v t="$raw" 'BEGIN { printf "%.1f C", t/1000 }')"
        printf '  %-24s %s\n' "${chip}:${lbl}" "$temp_c"
        found=1
      fi
    done
  done
fi

if (( found == 0 )); then
  echo "No thermal sensors exposed (common in VMs or containers)."
  echo "Tip: On physical hardware, install lm-sensors for detailed readings."
fi
