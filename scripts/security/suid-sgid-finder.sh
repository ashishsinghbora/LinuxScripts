#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: suid-sgid-finder.sh [options] [directory]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Directory to search (default: /usr/bin)
  -l, --limit NUM Max entries to display (default: 50)

Description:
  READ-ONLY finder listing SUID (4000) and SGID (2000) binaries within the
  specified directory. Defaults to /usr/bin to stay fast and focused.
EOF
  exit 0
}

DIR="/usr/bin"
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

echo "=== SUID / SGID File Finder (Read-Only) ==="
echo "Scanning: $DIR (limit: $LIMIT)"
echo ""

echo "--- SUID binaries ---"
suid="$(find "$DIR" -xdev -type f -perm -4000 2>/dev/null | sort | head -n "$LIMIT" || true)"
if [[ -n "$suid" ]]; then
  printf '%s\n' "$suid" | sed 's/^/  /'
else
  echo "  None found."
fi

echo ""
echo "--- SGID binaries ---"
sgid="$(find "$DIR" -xdev -type f -perm -2000 2>/dev/null | sort | head -n "$LIMIT" || true)"
if [[ -n "$sgid" ]]; then
  printf '%s\n' "$sgid" | sed 's/^/  /'
else
  echo "  None found."
fi
