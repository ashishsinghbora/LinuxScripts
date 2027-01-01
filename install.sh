#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: install.sh [options]

Options:
  -h, --help          Show this help message and exit
  --prefix DIR        Install symlink directory (default: ~/.local/bin)
  -n, --dry-run       Show actions without modifying files
  -f, --force         Overwrite an existing symlink/file after confirmation or with --yes
  -y, --yes           Skip overwrite confirmation prompt (only with --force)
  --uninstall         Remove the installed linux-toolbox symlink

Description:
  Creates a reversible symlink to bin/linux-toolbox in the chosen directory
  (default: ~/.local/bin) so 'linux-toolbox' can be run from anywhere.
  Never overwrites unrelated files or shell configs without permission.

Examples:
  ./install.sh
  ./install.sh --prefix /usr/local/bin
  ./install.sh --dry-run
  ./install.sh --uninstall
EOF
  exit 0
}

PREFIX="${HOME:-.}/.local/bin"
DRY_RUN=false
FORCE=false
AUTOYES=false
UNINSTALL=false

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    --prefix)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for --prefix is missing." >&2
        exit 1
      fi
      PREFIX="$2"
      shift
      ;;
    -n|--dry-run) DRY_RUN=true ;;
    -f|--force) FORCE=true ;;
    -y|--yes) AUTOYES=true ;;
    --uninstall) UNINSTALL=true ;;
    *)
      echo "Error: Unknown option: $1" >&2
      exit 1
      ;;
  esac
  shift
done

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SOURCE_BIN="$REPO_ROOT/bin/linux-toolbox"
TARGET_LINK="$PREFIX/linux-toolbox"

if [[ ! -f "$SOURCE_BIN" ]]; then
  echo "Error: Expected binary not found at $SOURCE_BIN" >&2
  exit 1
fi

if $UNINSTALL; then
  if [[ -L "$TARGET_LINK" ]]; then
    LINK_DEST="$(readlink "$TARGET_LINK")"
    if [[ "$LINK_DEST" == "$SOURCE_BIN" ]]; then
      if $DRY_RUN; then
        echo "[DRY RUN] Would remove symlink: $TARGET_LINK -> $LINK_DEST"
      else
        rm -f "$TARGET_LINK"
        echo "Uninstalled: removed $TARGET_LINK"
      fi
    else
      echo "Error: $TARGET_LINK points to '$LINK_DEST', not '$SOURCE_BIN'. Refusing to remove." >&2
      exit 1
    fi
  elif [[ -e "$TARGET_LINK" ]]; then
    echo "Error: $TARGET_LINK is not a symlink managed by this installer. Refusing to remove." >&2
    exit 1
  else
    echo "Nothing to uninstall: $TARGET_LINK does not exist."
  fi
  exit 0
fi

# Ensure source binary is executable
if [[ ! -x "$SOURCE_BIN" ]]; then
  if $DRY_RUN; then
    echo "[DRY RUN] Would run: chmod +x $SOURCE_BIN"
  else
    chmod +x "$SOURCE_BIN"
  fi
fi

# Handle existing target
if [[ -e "$TARGET_LINK" || -L "$TARGET_LINK" ]]; then
  if [[ -L "$TARGET_LINK" && "$(readlink "$TARGET_LINK")" == "$SOURCE_BIN" ]]; then
    echo "Already installed: $TARGET_LINK -> $SOURCE_BIN"
    exit 0
  fi
  if ! $FORCE; then
    echo "Error: $TARGET_LINK already exists. Use --force to replace it." >&2
    exit 1
  fi
  if ! $AUTOYES; then
    read -r -p "Replace existing '$TARGET_LINK'? [y/N] " resp
    case "$resp" in
      y|Y|yes|YES) ;;
      *) echo "Aborted."; exit 0 ;;
    esac
  fi
  if $DRY_RUN; then
    echo "[DRY RUN] Would replace existing $TARGET_LINK with symlink to $SOURCE_BIN"
    exit 0
  fi
  rm -f "$TARGET_LINK"
fi

if $DRY_RUN; then
  echo "[DRY RUN] Would create directory: $PREFIX"
  echo "[DRY RUN] Would create symlink: $TARGET_LINK -> $SOURCE_BIN"
  exit 0
fi

mkdir -p "$PREFIX"
ln -s "$SOURCE_BIN" "$TARGET_LINK"
echo "Installed: $TARGET_LINK -> $SOURCE_BIN"

case ":${PATH:-}:" in
  *":$PREFIX:"*)
    echo "Ready! Run: linux-toolbox"
    ;;
  *)
    echo ""
    echo "Note: '$PREFIX' is not currently in your PATH."
    echo "Add this line to your shell profile (~/.bashrc or ~/.zshrc):"
    echo "  export PATH=\"$PREFIX:\$PATH\""
    ;;
esac
