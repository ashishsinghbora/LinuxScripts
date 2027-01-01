#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: large-file-cleanup.sh [options] [directory]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Directory to inspect (default: current directory)
  -s, --size SZ   Minimum file size threshold (default: 100M)
  -l, --limit NUM Max files to display (default: 20)
  --delete        Interactively prompt to delete each listed file
  -n, --dry-run   Preview deletion candidates without deleting

Description:
  Read-only by default. Assists in reviewing large files inside a directory.
  Refuses to run --delete on '/'. Every deletion requires explicit confirmation.
EOF
  exit 0
}

DIR="."
SIZE="100M"
LIMIT=20
DO_DELETE=false
DRY_RUN=false

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      DIR="$2"; shift ;;
    -s|--size)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      SIZE="$2"; shift ;;
    -l|--limit)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -l requires a positive integer." >&2; exit 1
      fi
      LIMIT="$2"; shift ;;
    --delete) DO_DELETE=true ;;
    -n|--dry-run) DRY_RUN=true ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *) DIR="$1" ;;
  esac
  shift
done

if [[ ! -d "$DIR" ]]; then
  echo "Error: Directory '$DIR' does not exist." >&2
  exit 1
fi

ABS_DIR="$(realpath "$DIR")"
if $DO_DELETE && [[ "$ABS_DIR" == "/" ]]; then
  echo "Error: Refusing --delete on root '/'." >&2
  exit 1
fi

declare -a FILES=()
while IFS= read -r -d '' f; do
  FILES+=("$f")
  if (( ${#FILES[@]} >= LIMIT )); then
    break
  fi
done < <(find "$DIR" -xdev -type f -size +"$SIZE" -print0 2>/dev/null)

echo "=== Large File Cleanup Assistant: '$DIR' (> $SIZE) ==="
if [[ ${#FILES[@]} -eq 0 ]]; then
  echo "No files larger than $SIZE found."
  exit 0
fi

for f in "${FILES[@]}"; do
  sz="$(du -h "$f" 2>/dev/null | cut -f1 || echo "?")"
  printf '  %-9s %s\n' "$sz" "$f"
done

if ! $DO_DELETE; then
  echo ""
  echo "(Read-only mode. Pass --delete to confirm removals one by one.)"
  exit 0
fi

if $DRY_RUN; then
  echo ""
  echo "[DRY RUN] Would prompt to remove ${#FILES[@]} file(s)."
  exit 0
fi

for f in "${FILES[@]}"; do
  read -r -p "Delete '$f'? [y/N] " resp
  case "$resp" in
    y|Y|yes|YES)
      rm -f -- "$f"
      echo "  Deleted: $f"
      ;;
    *)
      echo "  Kept: $f"
      ;;
  esac
done
