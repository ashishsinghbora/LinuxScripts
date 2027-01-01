#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: find-large-files.sh [options]

Find files larger than a given size threshold.

Options:
  -h, --help   Show this help message and exit
  -s <size>    Size threshold for find (e.g., 10M, 100M, 1G; default: 100M)
  -d <dir>     Directory to search (default: current directory)
  -n <count>   Limit output to the top N largest files (default: all)

Examples:
  find-large-files.sh -s 50M -d /var/log -n 10
EOF
  exit 0
}

SIZE="100M"
DIR="."
COUNT=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -s|--size)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      SIZE="$2"
      shift
      ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      DIR="$2"
      shift
      ;;
    -n|--limit)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      COUNT="$2"
      shift
      ;;
    *)
      echo "Error: Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

if [[ ! -d "$DIR" ]]; then
  echo "Error: Directory '$DIR' does not exist." >&2
  exit 1
fi

if [[ -n "$COUNT" && ! "$COUNT" =~ ^[1-9][0-9]*$ ]]; then
  echo "Error: Limit (-n) must be a positive integer." >&2
  exit 1
fi

if ! command -v find >/dev/null 2>&1; then
  echo "Error: 'find' command not found." >&2
  exit 1
fi

echo "Searching for files larger than $SIZE in $DIR ..."

if sort -hr </dev/null >/dev/null 2>&1; then
  output="$(find "$DIR" -type f -size +"$SIZE" -exec du -h -- {} + 2>/dev/null | sort -hr || true)"
else
  output="$(find "$DIR" -type f -size +"$SIZE" -exec du -k -- {} + 2>/dev/null | sort -rn || true)"
fi

if [[ -z "$output" ]]; then
  echo "No files larger than $SIZE found in $DIR."
  exit 0
fi

if [[ -n "$COUNT" ]]; then
  printf '%s\n' "$output" | head -n "$COUNT"
else
  printf '%s\n' "$output"
fi
