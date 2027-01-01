#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: project-disk-usage.sh [options] [directory]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Root directory to analyze (default: current directory)
  --depth NUM     Max depth to search build artifacts (default: 4)

Description:
  Read-only disk usage report for development projects and common heavy
  artifact directories (node_modules, target, .venv, venv, __pycache__, dist,
  build, .git).
EOF
  exit 0
}

DIR="."
DEPTH=4

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      DIR="$2"; shift ;;
    --depth)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: --depth requires a positive integer." >&2; exit 1
      fi
      DEPTH="$2"; shift ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *) DIR="$1" ;;
  esac
  shift
done

if [[ ! -d "$DIR" ]]; then
  echo "Error: Directory '$DIR' does not exist." >&2
  exit 1
fi

echo "=== Project Disk Usage Analyzer: '$DIR' ==="
echo ""
echo "--- Top-level subdirectories ---"
if sort -hr </dev/null >/dev/null 2>&1; then
  du -sh "$DIR"/*/ 2>/dev/null | sort -hr | head -n 20 || echo "  (no subdirectories)"
else
  du -sk "$DIR"/*/ 2>/dev/null | sort -rn | head -n 20 || echo "  (no subdirectories)"
fi

echo ""
echo "--- Heavy dev artifact directories (depth <= $DEPTH) ---"
found=0
while IFS= read -r -d '' adir; do
  sz="$(du -sh "$adir" 2>/dev/null | cut -f1 || echo "?")"
  printf '  %-10s %s\n' "$sz" "$adir"
  found=$((found + 1))
done < <(find "$DIR" -maxdepth "$DEPTH" -type d \( -name node_modules -o -name target -o -name .venv -o -name venv -o -name __pycache__ -o -name dist -o -name build \) -prune -print0 2>/dev/null)

if (( found == 0 )); then
  echo "  None found."
fi
