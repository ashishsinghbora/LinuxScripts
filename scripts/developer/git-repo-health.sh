#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: git-repo-health.sh [options] [repo_dir]

Options:
  -h, --help      Show this help message and exit
  -d, --dir DIR   Path to Git repository (default: current directory)

Description:
  Read-only Git repository health check reporting branch, detached HEAD state,
  upstream sync status, dirty/untracked counts, stash count, and remotes.
EOF
  exit 0
}

REPO="."

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -d|--dir)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      REPO="$2"; shift ;;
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

TOP="$(git -C "$REPO" rev-parse --show-toplevel)"
BRANCH="$(git -C "$REPO" branch --show-current 2>/dev/null || true)"
STASH_CNT="$(git -C "$REPO" stash list 2>/dev/null | wc -l | tr -d '[:space:]')"
DIRTY_CNT="$(git -C "$REPO" status --porcelain 2>/dev/null | grep -cv '^??' || true)"
UNTRACKED_CNT="$(git -C "$REPO" status --porcelain 2>/dev/null | grep -c '^??' || true)"

echo "=== Git Repository Health: $TOP ==="
echo ""
if [[ -n "$BRANCH" ]]; then
  echo "Branch     : $BRANCH"
else
  echo "Branch     : DETACHED HEAD ($(git -C "$REPO" rev-parse --short HEAD 2>/dev/null || echo unknown))"
fi
echo "Staged/Mod : $DIRTY_CNT"
echo "Untracked  : $UNTRACKED_CNT"
echo "Stashes    : $STASH_CNT"

if UPSTREAM="$(git -C "$REPO" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)"; then
  COUNTS="$(git -C "$REPO" rev-list --left-right --count "${UPSTREAM}...HEAD" 2>/dev/null || echo "0 0")"
  BEHIND="$(awk '{print $1}' <<< "$COUNTS")"
  AHEAD="$(awk '{print $2}' <<< "$COUNTS")"
  echo "Upstream   : $UPSTREAM (ahead $AHEAD, behind $BEHIND)"
else
  echo "Upstream   : none configured"
fi

echo ""
echo "Remotes:"
git -C "$REPO" remote -v 2>/dev/null | sed 's/^/  /' || echo "  (none)"
