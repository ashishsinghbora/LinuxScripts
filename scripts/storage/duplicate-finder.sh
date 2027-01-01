#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: duplicate-finder.sh [options] [directory]

Options:
  -h, --help        Show this help message and exit
  -d, --dir DIR     Directory to scan (default: current directory)
  -m, --min-size B  Minimum file size in bytes (default: 1)

Description:
  Read-only duplicate file finder. Groups files by exact byte size first,
  then compares SHA-256 hashes. Safely handles spaces and Unicode filenames.
  Never deletes or modifies any files.
EOF
  exit 0
}

DIR="."
MIN_SIZE=1

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      DIR="$2"; shift ;;
    -m|--min-size)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[0-9]+$ ]]; then
        echo "Error: -m requires a non-negative integer (bytes)." >&2; exit 1
      fi
      MIN_SIZE="$2"; shift ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *) DIR="$1" ;;
  esac
  shift
done

if [[ ! -d "$DIR" ]]; then
  echo "Error: Directory '$DIR' does not exist." >&2
  exit 1
fi

HASH_CMD=()
if command -v sha256sum >/dev/null 2>&1; then
  HASH_CMD=(sha256sum)
elif command -v sha1sum >/dev/null 2>&1; then
  HASH_CMD=(sha1sum)
else
  echo "Error: Neither sha256sum nor sha1sum is available." >&2
  exit 1
fi

get_size() {
  if stat -c%s "$1" >/dev/null 2>&1; then
    stat -c%s "$1"
  else
    wc -c < "$1" | tr -d '[:space:]'
  fi
}

declare -A SIZE_LIST=()
declare -A SIZE_COUNT=()

while IFS= read -r -d '' f; do
  if ! sz="$(get_size "$f" 2>/dev/null)"; then
    continue
  fi
  [[ "$sz" =~ ^[0-9]+$ ]] || continue
  if (( sz < MIN_SIZE )); then continue; fi
  SIZE_COUNT["$sz"]=$(( ${SIZE_COUNT[$sz]:-0} + 1 ))
  if [[ -n "${SIZE_LIST[$sz]:-}" ]]; then
    SIZE_LIST["$sz"]+=$'\n'"$f"
  else
    SIZE_LIST["$sz"]="$f"
  fi
done < <(find "$DIR" -type f -print0 2>/dev/null)

declare -A HASH_LIST=()
declare -A HASH_COUNT=()
for sz in "${!SIZE_COUNT[@]}"; do
  if (( ${SIZE_COUNT[$sz]} < 2 )); then continue; fi
  while IFS= read -r f; do
    [[ -n "$f" ]] || continue
    if ! h="$("${HASH_CMD[@]}" -- "$f" 2>/dev/null | awk '{print $1}')"; then
      continue
    fi
    [[ -n "$h" ]] || continue
    key="${sz}:${h}"
    HASH_COUNT["$key"]=$(( ${HASH_COUNT[$key]:-0} + 1 ))
    if [[ -n "${HASH_LIST[$key]:-}" ]]; then
      HASH_LIST["$key"]+=$'\n'"$f"
    else
      HASH_LIST["$key"]="$f"
    fi
  done <<< "${SIZE_LIST[$sz]}"
done

echo "=== Duplicate File Report for '$DIR' ==="
echo "(Read-only scan; no files modified)"
echo ""
groups=0
for key in "${!HASH_COUNT[@]}"; do
  if (( ${HASH_COUNT[$key]} >= 2 )); then
    groups=$((groups + 1))
    sz="${key%%:*}"
    h="${key#*:}"
    echo "Group $groups (${sz} bytes | ${h:0:12}...):"
    while IFS= read -r f; do
      [[ -n "$f" ]] && printf '  - %s\n' "$f"
    done <<< "${HASH_LIST[$key]}"
    echo ""
  fi
done

if (( groups == 0 )); then
  echo "No duplicate files found."
fi
