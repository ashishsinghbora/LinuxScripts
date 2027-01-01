#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: mount-info.sh [options]

Options:
  -h, --help   Show this help message and exit
  -t <type>    Show only mounts of the specified filesystem type (e.g., ext4, nfs)

Description:
  Displays current mount points and their options.
  Uses findmnt when available, falling back to /proc/mounts.
EOF
  exit 0
}

filter_type=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -t|--type)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      filter_type="$2"
      shift
      ;;
    *)
      echo "Error: Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

if command -v findmnt >/dev/null 2>&1; then
  if [[ -n "$filter_type" ]]; then
    findmnt -t "$filter_type" -o SOURCE,TARGET,FSTYPE,OPTIONS
  else
    findmnt -o SOURCE,TARGET,FSTYPE,OPTIONS
  fi
elif [[ -r /proc/mounts ]]; then
  if [[ -n "$filter_type" ]]; then
    awk -v type="$filter_type" '$3 == type {print $1, $2, $3, $4}' /proc/mounts
  else
    cat /proc/mounts
  fi
else
  echo "Error: Neither findmnt nor /proc/mounts is available." >&2
  exit 1
fi
