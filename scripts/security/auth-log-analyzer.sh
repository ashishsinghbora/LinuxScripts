#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: auth-log-analyzer.sh [options]

Options:
  -h, --help       Show this help message and exit
  -n, --lines NUM  Number of recent lines to scan (default: 200)

Description:
  READ-ONLY analyzer summarizing recent login/authentication activity,
  failed SSH/PAM attempts, and sudo invocations from journalctl,
  /var/log/auth.log, /var/log/secure, and 'last'.
EOF
  exit 0
}

LINES=200

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -n|--lines)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -n requires a positive integer." >&2; exit 1
      fi
      LINES="$2"; shift ;;
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

echo "=== Authentication & Login Log Analyzer (Read-Only) ==="
echo ""

echo "--- Recent successful logins (last) ---"
if command -v last >/dev/null 2>&1; then
  last -n 10 2>/dev/null | sed 's/^/  /' || echo "  (unable to read wtmp)"
else
  echo "  'last' command not installed."
fi
echo ""

AUTH_DATA=""
if command -v journalctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
  AUTH_DATA="$(journalctl --no-pager -n "$LINES" -u sshd -u ssh -t sudo -t sshd 2>/dev/null || true)"
fi
if [[ -z "$AUTH_DATA" ]]; then
  for log in /var/log/auth.log /var/log/secure; do
    if [[ -r "$log" ]]; then
      AUTH_DATA="$(tail -n "$LINES" "$log" 2>/dev/null || true)"
      break
    fi
  done
fi

if [[ -z "$AUTH_DATA" ]]; then
  echo "No readable authentication logs found (may require root or systemd-journal group)."
  exit 0
fi

failed_cnt="$(printf '%s\n' "$AUTH_DATA" | grep -ciE '(failed password|authentication failure|invalid user)' || true)"
accepted_cnt="$(printf '%s\n' "$AUTH_DATA" | grep -ciE 'accepted (publickey|password)' || true)"
sudo_cnt="$(printf '%s\n' "$AUTH_DATA" | grep -ciE 'sudo(\[[0-9]+\])?:' || true)"

echo "--- Summary (last $LINES matching entries) ---"
echo "  Failed auth attempts : $failed_cnt"
echo "  Accepted SSH logins  : $accepted_cnt"
echo "  Sudo entries         : $sudo_cnt"
