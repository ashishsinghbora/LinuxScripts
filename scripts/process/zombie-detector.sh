#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: zombie-detector.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Detects zombie (defunct, state Z) processes and displays their parent PID
  so administrators can inspect or restart the responsible parent process.
  Strictly read-only.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Zombie Process Detector ==="
echo ""

if ! command -v ps >/dev/null 2>&1; then
  echo "Error: 'ps' command not found." >&2
  exit 1
fi

zombies="$(ps -eo pid,ppid,stat,user,comm 2>/dev/null | awk 'NR>1 && $3 ~ /Z/' || true)"
if [[ -z "$zombies" ]]; then
  echo "No zombie processes detected."
  exit 0
fi

count="$(printf '%s\n' "$zombies" | wc -l | tr -d '[:space:]')"
echo "Detected $count zombie process(es):"
printf '  %-8s %-8s %-6s %-12s %s\n' "PID" "PPID" "STAT" "USER" "COMMAND"
while IFS= read -r line; do
  printf '  %s\n' "$line"
done <<< "$zombies"
echo ""
echo "Note: Zombies cannot be killed directly; inspect or restart their parent (PPID)."
