#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: disk-usage.sh [options]

Options:
  -h, --help   Show this help message and exit
  --json       Output mounted filesystem usage as JSON

Description:
  Displays human-readable disk usage for mounted filesystems,
  excluding virtual temporary filesystems when supported by df.
EOF
  exit 0
}

JSON_MODE=false

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    --json) JSON_MODE=true ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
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

if ! command -v df >/dev/null 2>&1; then
  echo "Error: 'df' command not found." >&2
  exit 1
fi

if $JSON_MODE; then
  printf '{\n  "filesystems": [\n'
  first=true
  while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    read -r fs size used avail pct mnt <<< "$line" || continue
    if $first; then first=false; else printf ',\n'; fi
    printf '    {"filesystem": "%s", "size": "%s", "used": "%s", "available": "%s", "use_pct": "%s", "mount": "%s"}' \
      "$(json_escape "${fs:-}")" "$(json_escape "${size:-}")" "$(json_escape "${used:-}")" \
      "$(json_escape "${avail:-}")" "$(json_escape "${pct:-}")" "$(json_escape "${mnt:-}")"
  done < <(df -Ph 2>/dev/null | tail -n +2 || true)
  printf '\n  ]\n}\n'
  exit 0
fi

echo "Disk usage:"
echo ""

if df -hT --exclude-type=tmpfs --exclude-type=devtmpfs >/dev/null 2>&1; then
  df -hT --exclude-type=tmpfs --exclude-type=devtmpfs
elif df -hT >/dev/null 2>&1; then
  df -hT
else
  df -h
fi
