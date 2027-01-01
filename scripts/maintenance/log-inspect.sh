#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: log-inspect.sh [options] -f <logfile>

Options:
  -f <logfile>   Path to the log file to inspect (required)
  -n <lines>     Number of tail lines to display (default: 20)
  -e <pattern>   Case-insensitive grep pattern to filter output (optional)
  -h, --help     Show this help message and exit

Description:
  Safely displays the last N lines of a log file, optionally filtering
  by a pattern. Warns when the log file exceeds 100 MB.
EOF
  exit 0
}

lines=20
pattern=""
logfile=""

while (( "$#" )); do
  case "$1" in
    -f|--file)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      logfile="$2"
      shift
      ;;
    -n|--lines)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      lines="$2"
      shift
      ;;
    -e|--pattern)
      if [[ $# -lt 2 ]]; then
        echo "Error: Argument for $1 is missing." >&2
        exit 1
      fi
      pattern="$2"
      shift
      ;;
    -h|--help) show_help ;;
    *)
      echo "Error: Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

if [[ -z "$logfile" ]]; then
  echo "Error: Log file (-f) is required." >&2
  echo "Run 'log-inspect.sh --help' for usage." >&2
  exit 1
fi

if [[ ! "$lines" =~ ^[1-9][0-9]*$ ]]; then
  echo "Error: Line count (-n) must be a positive integer." >&2
  exit 1
fi

if [[ ! -f "$logfile" || ! -r "$logfile" ]]; then
  echo "Error: Log file '$logfile' does not exist or is not readable." >&2
  exit 1
fi

max_size=$((100 * 1024 * 1024))
if stat -c%s "$logfile" >/dev/null 2>&1; then
  file_size=$(stat -c%s "$logfile")
else
  file_size=$(wc -c < "$logfile" | tr -d '[:space:]')
fi

if [[ "$file_size" =~ ^[0-9]+$ ]] && (( file_size > max_size )); then
  echo "Warning: log file is larger than 100M (${file_size} bytes). Displaying only the last $lines lines."
fi

if [[ -n "$pattern" ]]; then
  tail -n "$lines" -- "$logfile" | grep -i -- "$pattern" || true
else
  tail -n "$lines" -- "$logfile"
fi
