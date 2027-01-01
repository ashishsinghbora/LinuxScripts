#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: temp-files-analyzer.sh [options]

Options:
  -h, --help    Show this help message and exit
  --days NUM    Threshold in days for aging files (default: 7)

Description:
  READ-ONLY analyzer summarizing disk usage and aged file counts inside
  /tmp, /var/tmp, and ~/.cache. Never deletes any files or sockets.
EOF
  exit 0
}

DAYS=7

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    --days)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[0-9]+$ ]]; then
        echo "Error: --days requires a non-negative integer." >&2; exit 1
      fi
      DAYS="$2"; shift ;;
    *) echo "Error: Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

analyze_dir() {
  local path="$1"
  if [[ ! -d "$path" ]]; then
    return 0
  fi
  local sz total aged
  sz="$(du -sh "$path" 2>/dev/null | cut -f1 || echo unknown)"
  total="$({ find "$path" -maxdepth 3 -type f 2>/dev/null || true; } | wc -l | tr -d '[:space:]')"
  aged="$({ find "$path" -maxdepth 3 -type f -mtime +"$DAYS" 2>/dev/null || true; } | wc -l | tr -d '[:space:]')"
  printf '  %-28s size=%-9s files=%-7s older_than_%dd=%s\n' "$path" "$sz" "$total" "$DAYS" "$aged"
}

echo "=== Temporary Files Analyzer (Read-Only) ==="
echo ""
analyze_dir "/tmp"
analyze_dir "/var/tmp"
if [[ -n "${HOME:-}" ]]; then
  analyze_dir "$HOME/.cache"
fi
echo ""
echo "Note: Read-only analysis; no temporary files were deleted."
