#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: broken-symlinks.sh [options] [directory]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Directory to scan (default: current directory)
  --delete        Remove discovered broken symlinks (requires confirmation)
  -n, --dry-run   Preview removals without deleting (only with --delete)
  -y, --yes       Skip confirmation prompt (only with --delete)

Description:
  Read-only by default. Finds broken symbolic links safely, handling spaces
  and Unicode filenames. Deleting requires explicit --delete plus confirmation.
EOF
  exit 0
}

DIR="."
DO_DELETE=false
DRY_RUN=false
AUTOYES=false

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      DIR="$2"; shift ;;
    --delete) DO_DELETE=true ;;
    -n|--dry-run) DRY_RUN=true ;;
    -y|--yes) AUTOYES=true ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *) DIR="$1" ;;
  esac
  shift
done

if [[ ! -d "$DIR" ]]; then
  echo "Error: Directory '$DIR' does not exist." >&2
  exit 1
fi

declare -a BROKEN=()
while IFS= read -r -d '' link; do
  if [[ ! -e "$link" ]]; then
    BROKEN+=("$link")
  fi
done < <(find "$DIR" -xdev -type l -print0 2>/dev/null)

echo "=== Broken Symlinks Report: '$DIR' ==="
if [[ ${#BROKEN[@]} -eq 0 ]]; then
  echo "No broken symlinks found."
  exit 0
fi

echo "Found ${#BROKEN[@]} broken symlink(s):"
for l in "${BROKEN[@]}"; do
  printf '  - %s -> %s\n' "$l" "$(readlink "$l" 2>/dev/null || echo unknown)"
done

if ! $DO_DELETE; then
  echo ""
  echo "(Read-only mode. Pass --delete to remove them.)"
  exit 0
fi

if $DRY_RUN; then
  echo ""
  echo "[DRY RUN] Would remove ${#BROKEN[@]} broken symlink(s)."
  exit 0
fi

if ! $AUTOYES; then
  read -r -p "Remove all ${#BROKEN[@]} broken symlink(s)? [y/N] " resp
  case "$resp" in
    y|Y|yes|YES) ;;
    *) echo "Aborted."; exit 0 ;;
  esac
fi

for l in "${BROKEN[@]}"; do
  rm -f -- "$l"
  echo "Removed: $l"
done
