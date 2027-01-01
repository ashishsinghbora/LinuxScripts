#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: config-summary.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Displays a read-only summary of key system configuration settings:
  OS, hostname, timezone, locale, kernel parameters, shell limits, and DNS.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== System Configuration Summary ==="
echo ""
echo "Hostname : $(hostname 2>/dev/null || uname -n)"
if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  echo "OS       : $(. /etc/os-release && printf '%s' "${PRETTY_NAME:-Linux}")"
fi
echo "Kernel   : $(uname -r) ($(uname -m))"
echo "Locale   : ${LANG:-unset}"
if [[ -L /etc/localtime ]]; then
  echo "Timezone : $(readlink /etc/localtime | sed 's|.*/zoneinfo/||')"
elif [[ -r /etc/timezone ]]; then
  echo "Timezone : $(< /etc/timezone)"
else
  echo "Timezone : $(date +%Z 2>/dev/null || echo unknown)"
fi

echo ""
echo "--- Key Sysctl Parameters ---"
for key in kernel.hostname vm.swappiness fs.file-max net.ipv4.ip_forward net.ipv4.conf.all.rp_filter; do
  proc_path="/proc/sys/${key//.//}"
  if [[ -r "$proc_path" ]]; then
    printf '  %-34s = %s\n' "$key" "$(< "$proc_path")"
  fi
done

echo ""
echo "--- Shell Limits (ulimit) ---"
echo "  Open files (-n) : $(ulimit -n 2>/dev/null || echo unknown)"
echo "  Processes  (-u) : $(ulimit -u 2>/dev/null || echo unknown)"

echo ""
echo "--- DNS Resolvers (/etc/resolv.conf) ---"
if [[ -r /etc/resolv.conf ]]; then
  grep -E '^(nameserver|search)' /etc/resolv.conf | sed 's/^/  /' || echo "  (none)"
else
  echo "  (/etc/resolv.conf not readable)"
fi
