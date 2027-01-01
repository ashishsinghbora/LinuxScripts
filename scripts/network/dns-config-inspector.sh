#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: dns-config-inspector.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Read-only DNS configuration inspector covering /etc/resolv.conf,
  /etc/nsswitch.conf, /etc/hosts, and systemd-resolved (resolvectl) if active.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== DNS Configuration Inspector ==="
echo ""

echo "--- /etc/resolv.conf ---"
if [[ -L /etc/resolv.conf ]]; then
  echo "  (symlink -> $(readlink /etc/resolv.conf))"
fi
if [[ -r /etc/resolv.conf ]]; then
  grep -vE '^[[:space:]]*(#|$)' /etc/resolv.conf | sed 's/^/  /' || echo "  (empty)"
else
  echo "  (/etc/resolv.conf not readable)"
fi
echo ""

echo "--- /etc/nsswitch.conf (hosts line) ---"
if [[ -r /etc/nsswitch.conf ]]; then
  grep '^hosts:' /etc/nsswitch.conf | sed 's/^/  /' || echo "  (no hosts line)"
else
  echo "  (not readable)"
fi
echo ""

echo "--- /etc/hosts (active entries) ---"
if [[ -r /etc/hosts ]]; then
  grep -vE '^[[:space:]]*(#|$)' /etc/hosts | sed 's/^/  /' || echo "  (empty)"
else
  echo "  (not readable)"
fi
echo ""

if command -v resolvectl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
  echo "--- resolvectl status (DNS summary) ---"
  resolvectl status 2>/dev/null | grep -E '^(Global|Link |Current DNS|DNS Servers|DNS Domain)' | head -n 30 | sed 's/^/  /' || echo "  (resolvectl unavailable)"
fi
