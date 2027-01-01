#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: boot-troubleshoot.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Read-only boot diagnostics: checks kernel taint flags, boot errors from
  journalctl or dmesg, slow systemd units, failed units, and OpenRC status.
  Gracefully handles containers and minimal environments.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Boot Troubleshooting Report ==="
echo ""

if [[ -r /proc/sys/kernel/tainted ]]; then
  taint="$(< /proc/sys/kernel/tainted)"
  if [[ "$taint" == "0" ]]; then
    echo "Kernel taint : 0 (clean)"
  else
    echo "Kernel taint : $taint (non-zero; proprietary module or warning)"
  fi
fi

if [[ -r /proc/cmdline ]]; then
  echo "Kernel args  : $(< /proc/cmdline)"
fi
echo ""

if [[ -d /run/systemd/system ]] && command -v systemctl >/dev/null 2>&1; then
  echo "--- Failed systemd units ---"
  out="$(systemctl --failed --no-legend 2>/dev/null || true)"
  if [[ -n "$out" ]]; then printf '%s\n' "$out"; else echo "  None"; fi
  echo ""
  if command -v systemd-analyze >/dev/null 2>&1; then
    echo "--- Boot timing ---"
    systemd-analyze 2>/dev/null || echo "  (systemd-analyze unavailable)"
    echo ""
    echo "--- Slowest 10 units ---"
    (systemd-analyze blame 2>/dev/null || true) | head -n 10
    echo ""
  fi
elif command -v rc-status >/dev/null 2>&1; then
  echo "--- OpenRC crashed services ---"
  rc-status --crashed 2>/dev/null || echo "  None"
  echo ""
fi

echo "--- Current boot errors ---"
if command -v journalctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
  (journalctl -b -p err --no-pager -n 20 2>/dev/null || echo "  (journal errors not readable without privileges)")
elif command -v dmesg >/dev/null 2>&1; then
  (dmesg --level=err,crit 2>/dev/null | tail -n 20 || echo "  (dmesg not readable without privileges)")
else
  echo "  No boot error source available."
fi
