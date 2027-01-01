#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: world-writable-finder.sh [options] [directory]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Directory to scan (default: current directory)
  -l, --limit NUM Max entries per section (default: 50)

Description:
  READ-ONLY finder for world-writable regular files and directories missing
  the sticky bit. Skips symlinks and stays on a single filesystem (-xdev).
EOF
  exit 0
}

DIR="."
LIMIT=50

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      DIR="$2"; shift ;;
    -l|--limit)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -l requires a positive integer." >&2; exit 1
      fi
      LIMIT="$2"; shift ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *) DIR="$1" ;;
  esac
  shift
done

if [[ ! -d "$DIR" ]]; then
  echo "Error: Directory '$DIR' does not exist." >&2
  exit 1
fi

echo "=== World-Writable File & Directory Finder (Read-Only) ==="
echo "Scanning: $DIR"
echo ""

echo "--- World-writable files ---"
files="$(find "$DIR" -xdev -type f -perm -0002 2>/dev/null | sort | head -n "$LIMIT" || true)"
if [[ -n "$files" ]]; then
  printf '%s\n' "$files" | sed 's/^/  /'
else
  echo "  None found."
fi

echo ""
echo "--- World-writable directories WITHOUT sticky bit ---"
dirs="$(find "$DIR" -xdev -type d -perm -0002 ! -perm -1000 2>/dev/null | sort | head -n "$LIMIT" || true)"
if [[ -n "$dirs" ]]; then
  printf '%s\n' "$dirs" | sed 's/^/  /'
else
  echo "  None found."
fi
