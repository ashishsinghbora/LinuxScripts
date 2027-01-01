#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: cron-inspector.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Read-only inspector for scheduled tasks: current user crontab, /etc/crontab,
  /etc/cron.* directories, and active systemd timers (if available).
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Scheduled Tasks & Cron Inspector ==="
echo ""

echo "--- Current User Crontab ---"
if command -v crontab >/dev/null 2>&1; then
  crontab -l 2>/dev/null | grep -vE '^[[:space:]]*(#|$)' || echo "  (no active entries)"
else
  echo "  crontab command not installed."
fi
echo ""

echo "--- /etc/crontab ---"
if [[ -r /etc/crontab ]]; then
  grep -vE '^[[:space:]]*(#|$)' /etc/crontab | sed 's/^/  /' || echo "  (empty)"
else
  echo "  (not present or unreadable)"
fi
echo ""

echo "--- /etc/cron.* Directories ---"
found_any=false
for d in /etc/cron.d /etc/cron.hourly /etc/cron.daily /etc/cron.weekly /etc/cron.monthly; do
  if [[ -d "$d" ]]; then
    entries="$(find "$d" -maxdepth 1 -type f 2>/dev/null | sort || true)"
    if [[ -n "$entries" ]]; then
      found_any=true
      echo "  [$d]"
      while IFS= read -r f; do
        [[ -n "$f" ]] && printf '    - %s\n' "$(basename "$f")"
      done <<< "$entries"
    fi
  fi
done
if ! $found_any; then echo "  (no entries found)"; fi
echo ""

echo "--- Systemd Timers ---"
if [[ -d /run/systemd/system ]] && command -v systemctl >/dev/null 2>&1; then
  systemctl list-timers --all --no-pager 2>/dev/null || echo "  (unable to query timers)"
else
  echo "  systemd not active on this system."
fi
