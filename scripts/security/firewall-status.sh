#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: firewall-status.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  READ-ONLY firewall status inspector checking ufw, firewalld, nftables,
  and iptables. Never alters firewall rules or service state.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Firewall Status Inspector (Read-Only) ==="
echo ""

found=0
if command -v ufw >/dev/null 2>&1; then
  found=1
  echo "--- ufw ---"
  ufw status 2>&1 || echo "  (requires root privileges to inspect ufw)"
  echo ""
fi

if command -v firewall-cmd >/dev/null 2>&1; then
  found=1
  echo "--- firewalld ---"
  firewall-cmd --state 2>&1 || echo "  (firewalld not running or requires privileges)"
  echo ""
fi

if command -v nft >/dev/null 2>&1; then
  found=1
  echo "--- nftables ---"
  nft list ruleset 2>/dev/null | head -n 40 || echo "  (requires root privileges to read nftables ruleset)"
  echo ""
fi

if command -v iptables >/dev/null 2>&1; then
  found=1
  echo "--- iptables ---"
  iptables -L -n 2>/dev/null | head -n 30 || echo "  (requires root privileges to read iptables rules)"
  echo ""
fi

if (( found == 0 )); then
  echo "No firewall CLI tools (ufw, firewall-cmd, nft, iptables) found."
fi
echo "Note: Strictly read-only; no rules were changed."
