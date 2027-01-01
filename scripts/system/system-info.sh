#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: system-info.sh [options]

Options:
  -h, --help    Show this help message and exit
  --json        Output system information as JSON

Description:
  Displays basic system information including OS distribution, hostname,
  kernel version, architecture, uptime, CPU, memory, and root disk usage.
EOF
  exit 0
}

JSON_MODE=false

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    --json) JSON_MODE=true ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

json_escape() {
  local s="${1-}"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\n'/\\n}"
  s="${s//$'\r'/\\r}"
  s="${s//$'\t'/\\t}"
  printf '%s' "$s"
}

get_hostname() {
  if command -v hostname >/dev/null 2>&1; then
    hostname
  else
    uname -n
  fi
}

get_os() {
  if command -v lsb_release >/dev/null 2>&1; then
    lsb_release -ds
  elif [[ -f /etc/os-release ]]; then
    # shellcheck source=/dev/null
    . /etc/os-release
    printf '%s\n' "${PRETTY_NAME:-Linux}"
  else
    uname -s
  fi
}

HOSTNAME_VAL="$(get_hostname)"
KERNEL_VAL="$(uname -r)"
ARCH_VAL="$(uname -m)"
UPTIME_VAL="$(uptime -p 2>/dev/null || uptime)"
OS_VAL="$(get_os)"
SHELL_VAL="${SHELL##*/}"
USER_VAL="${USER:-$(whoami)}"

if $JSON_MODE; then
  CPU_MODEL="unknown"
  if [[ -r /proc/cpuinfo ]]; then
    CPU_MODEL="$(awk -F: '/^model name/ {sub(/^[ \t]+/,"",$2); print $2; exit}' /proc/cpuinfo || true)"
    CPU_MODEL="${CPU_MODEL:-unknown}"
  fi
  MEM_TOTAL_KB=0
  MEM_AVAIL_KB=0
  if [[ -r /proc/meminfo ]]; then
    MEM_TOTAL_KB="$(awk '/^MemTotal:/ {print $2; exit}' /proc/meminfo || echo 0)"
    MEM_AVAIL_KB="$(awk '/^MemAvailable:/ {print $2; exit}' /proc/meminfo || echo 0)"
  fi
  ROOT_SIZE="unknown"
  ROOT_USED="unknown"
  ROOT_USE_PCT="unknown"
  if command -v df >/dev/null 2>&1; then
    read -r _ ROOT_SIZE ROOT_USED _ ROOT_USE_PCT _ < <(df -Ph / 2>/dev/null | awk 'NR==2') || true
  fi
  printf '{\n'
  printf '  "hostname": "%s",\n' "$(json_escape "$HOSTNAME_VAL")"
  printf '  "os": "%s",\n' "$(json_escape "$OS_VAL")"
  printf '  "kernel": "%s",\n' "$(json_escape "$KERNEL_VAL")"
  printf '  "arch": "%s",\n' "$(json_escape "$ARCH_VAL")"
  printf '  "uptime": "%s",\n' "$(json_escape "$UPTIME_VAL")"
  printf '  "user": "%s",\n' "$(json_escape "$USER_VAL")"
  printf '  "shell": "%s",\n' "$(json_escape "$SHELL_VAL")"
  printf '  "cpu_model": "%s",\n' "$(json_escape "$CPU_MODEL")"
  printf '  "memory_total_kb": %s,\n' "${MEM_TOTAL_KB:-0}"
  printf '  "memory_available_kb": %s,\n' "${MEM_AVAIL_KB:-0}"
  printf '  "root_disk": {"size": "%s", "used": "%s", "use_pct": "%s"}\n' \
    "$(json_escape "$ROOT_SIZE")" "$(json_escape "$ROOT_USED")" "$(json_escape "$ROOT_USE_PCT")"
  printf '}\n'
  exit 0
fi

echo "================================"
echo "      SYSTEM INFORMATION        "
echo "================================"
echo ""
echo "Hostname : $HOSTNAME_VAL"
echo "Kernel   : $KERNEL_VAL"
echo "Arch     : $ARCH_VAL"
echo "Uptime   : $UPTIME_VAL"
echo "OS       : $OS_VAL"
echo "Shell    : $SHELL_VAL"
echo "User     : $USER_VAL"

echo ""
echo "CPU:"
if command -v lscpu >/dev/null 2>&1; then
  lscpu | grep -E 'Model name|CPU\(s\):' | head -n 2
else
  grep -m 1 "model name" /proc/cpuinfo 2>/dev/null || echo "Unknown CPU"
fi

echo ""
echo "Memory:"
if command -v free >/dev/null 2>&1; then
  free -h
else
  head -n 3 /proc/meminfo
fi

echo ""
echo "Root Disk:"
df -h / | tail -n 1
