#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: network-info.sh [options]

Options:
  -h, --help    Show this help message and exit
  --json        Output network information as JSON

Description:
  Displays information about network hostname, network interfaces, IP addresses,
  default routing, and active DNS servers.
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

if $JSON_MODE; then
  hname="$(get_hostname)"
  def_gw=""
  def_iface=""
  if command -v ip >/dev/null 2>&1; then
    read -r def_gw def_iface < <(ip route 2>/dev/null | awk '/^default/ {print $3, $5; exit}' || true) || true
  fi
  printf '{\n'
  printf '  "hostname": "%s",\n' "$(json_escape "$hname")"
  printf '  "default_gateway": "%s",\n' "$(json_escape "${def_gw:-}")"
  printf '  "default_interface": "%s",\n' "$(json_escape "${def_iface:-}")"
  printf '  "interfaces": ['
  first=true
  if [[ -d /sys/class/net ]]; then
    for dev in /sys/class/net/*; do
      [[ -d "$dev" ]] || continue
      name="$(basename "$dev")"
      state="$(cat "$dev/operstate" 2>/dev/null || echo unknown)"
      addr=""
      if command -v ip >/dev/null 2>&1; then
        addr="$(ip -o -4 addr show dev "$name" 2>/dev/null | awk '{print $4; exit}' || true)"
      fi
      if $first; then first=false; else printf ', '; fi
      printf '{"name": "%s", "state": "%s", "ipv4": "%s"}' \
        "$(json_escape "$name")" "$(json_escape "$state")" "$(json_escape "$addr")"
    done
  fi
  printf '],\n'
  printf '  "dns_servers": ['
  first=true
  if [[ -r /etc/resolv.conf ]]; then
    while IFS= read -r ns; do
      [[ -n "$ns" ]] || continue
      if $first; then first=false; else printf ', '; fi
      printf '"%s"' "$(json_escape "$ns")"
    done < <(awk '/^nameserver[ \t]+/ {print $2}' /etc/resolv.conf || true)
  fi
  printf ']\n'
  printf '}\n'
  exit 0
fi

echo "================================"
echo "      NETWORK INFORMATION       "
echo "================================"
echo ""
echo "Hostname:"
get_hostname

echo ""
echo "Interfaces:"
if command -v ip >/dev/null 2>&1; then
  ip -brief address || ip addr
elif command -v ifconfig >/dev/null 2>&1; then
  ifconfig
else
  echo "Neither 'ip' nor 'ifconfig' command found."
fi

echo ""
echo "Default route:"
if command -v ip >/dev/null 2>&1; then
  ip route | grep default || echo "No default route found."
elif command -v route >/dev/null 2>&1; then
  route -n | grep -E '^0.0.0.0' || echo "No default route found."
else
  echo "Routing tools not available."
fi

echo ""
echo "DNS:"
if command -v resolvectl >/dev/null 2>&1; then
  resolvectl status 2>/dev/null | grep -E 'DNS Servers|Current DNS Server' || true
elif [[ -f /etc/resolv.conf ]]; then
  grep '^nameserver' /etc/resolv.conf || true
else
  echo "DNS configuration not found."
fi
