#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: git-untracked-analyzer.sh [options] [repo_dir]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Path to Git repository (default: current directory)
  -l, --limit NUM Max items per section (default: 30)

Description:
  Read-only analyzer listing untracked and ignored files in a Git repository.
  Never cleans or deletes any files.
EOF
  exit 0
}

REPO="."
LIMIT=30

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      REPO="$2"; shift ;;
    -l|--limit)
      if [[ -z "${2-}" || ! "${2-}" =~ ^[1-9][0-9]*$ ]]; then
        echo "Error: -l requires a positive integer." >&2; exit 1
      fi
      LIMIT="$2"; shift ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *) REPO="$1" ;;
  esac
  shift
done

if ! command -v git >/dev/null 2>&1; then
  echo "Error: 'git' command not found." >&2
  exit 1
fi

if [[ ! -d "$REPO" ]] || ! git -C "$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Error: '$REPO' is not inside a Git repository." >&2
  exit 1
fi

echo "=== Git Untracked & Ignored File Analyzer (Read-Only) ==="
echo ""

echo "--- Untracked files ---"
untracked="$(git -C "$REPO" ls-files --others --exclude-standard 2>/dev/null || true)"
if [[ -n "$untracked" ]]; then
  total="$(printf '%s\n' "$untracked" | wc -l | tr -d '[:space:]')"
  echo "  Total: $total"
  printf '%s\n' "$untracked" | head -n "$LIMIT" | sed 's/^/  - /'
else
  echo "  None."
fi

echo ""
echo "--- Ignored files (sample) ---"
ignored="$(git -C "$REPO" ls-files --others --ignored --exclude-standard 2>/dev/null || true)"
if [[ -n "$ignored" ]]; then
  total="$(printf '%s\n' "$ignored" | wc -l | tr -d '[:space:]')"
  echo "  Total: $total"
  printf '%s\n' "$ignored" | head -n "$LIMIT" | sed 's/^/  - /'
else
  echo "  None."
fi
