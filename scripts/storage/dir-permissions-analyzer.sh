#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: dir-permissions-analyzer.sh [options] [directory]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Directory to inspect (default: current directory)
  --depth NUM     Max traversal depth (default: 2)

Description:
  Read-only analyzer showing directory permissions, ownership, and flagging
  world-writable directories lacking the sticky bit.
EOF
  exit 0
}

DIR="."
DEPTH=2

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

echo "=== Directory Permissions Analyzer: '$DIR' (depth $DEPTH) ==="
echo ""
while IFS= read -r -d '' d; do
  if stat -c "%a %U:%G" "$d" >/dev/null 2>&1; then
    meta="$(stat -c "%a %U:%G" "$d")"
  else
    meta="$(find "$d" -maxdepth 0 -printf '%m %u:%g\n' 2>/dev/null || printf 'unknown')"
  fi
  flag=""
  mode="${meta%% *}"
  if [[ "$mode" =~ ^[0-7]{3,4}$ ]]; then
    last_digit="${mode: -1}"
    sticky=0
    if (( ${#mode} == 4 )) && (( (8#${mode:0:1} & 1) == 1 )); then
      sticky=1
    fi
    if (( (8#$last_digit & 2) == 2 && sticky == 0 )); then
      flag="  [WARN: world-writable without sticky bit]"
    fi
  fi
  printf '  %-24s %s%s\n' "$meta" "$d" "$flag"
done < <(find "$DIR" -maxdepth "$DEPTH" -type d -print0 2>/dev/null)
