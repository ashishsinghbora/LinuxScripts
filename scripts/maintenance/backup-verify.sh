#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: backup-verify.sh [options] <archive_file>

Options:
  -h, --help         Show this help message and exit
  -s, --sha256 FILE  Verify SHA-256 checksum against FILE (or expected hash)

Description:
  Read-only integrity verifier for backup archives (.tar, .tar.gz, .tgz,
  .tar.bz2, .tar.xz, .zip). Tests archive readability, counts entries, and
  optionally verifies a SHA-256 checksum.
EOF
  exit 0
}

EXPECTED_HASH=""
ARCHIVE=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    -s|--sha256)
      if [[ -z "${2-}" || "${2-}" == -* ]]; then
        echo "Error: Argument for $1 is missing." >&2; exit 1
      fi
      EXPECTED_HASH="$2"; shift ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$ARCHIVE" ]]; then
        ARCHIVE="$1"
      else
        echo "Error: Unexpected argument: $1" >&2; exit 1
      fi
      ;;
  esac
  shift
done

if [[ -z "$ARCHIVE" ]]; then
  echo "Error: Archive file is required." >&2
  echo "Run 'backup-verify.sh --help' for usage." >&2
  exit 1
fi

if [[ ! -f "$ARCHIVE" || ! -r "$ARCHIVE" ]]; then
  echo "Error: Archive '$ARCHIVE' does not exist or is unreadable." >&2
  exit 1
fi

echo "=== Backup Integrity Verification ==="
echo "Archive : $ARCHIVE"
echo "Size    : $(du -h "$ARCHIVE" | cut -f1)"

if [[ -n "$EXPECTED_HASH" ]]; then
  if ! command -v sha256sum >/dev/null 2>&1; then
    echo "Error: sha256sum not available for checksum verification." >&2
    exit 1
  fi
  actual="$(sha256sum -- "$ARCHIVE" | awk '{print $1}')"
  target="$EXPECTED_HASH"
  if [[ -f "$EXPECTED_HASH" ]]; then
    target="$(awk '{print $1}' "$EXPECTED_HASH" | head -n 1)"
  fi
  if [[ "$actual" == "$target" ]]; then
    echo "SHA-256 : PASS ($actual)"
  else
    echo "SHA-256 : FAIL (expected $target, got $actual)" >&2
    exit 1
  fi
fi

entries=0
case "$ARCHIVE" in
  *.tar|*.tar.gz|*.tgz|*.tar.bz2|*.tbz2|*.tar.xz|*.txz)
    if ! command -v tar >/dev/null 2>&1; then
      echo "Error: 'tar' command not found." >&2; exit 1
    fi
    entries="$(tar -tf "$ARCHIVE" | wc -l | tr -d '[:space:]')"
    echo "Format  : tar archive"
    echo "Entries : $entries"
    ;;
  *.zip)
    if command -v unzip >/dev/null 2>&1; then
      unzip -t "$ARCHIVE" >/dev/null
      entries="$(unzip -Z1 "$ARCHIVE" | wc -l | tr -d '[:space:]')"
      echo "Format  : zip archive"
      echo "Entries : $entries"
    else
      echo "Error: 'unzip' command not found." >&2; exit 1
    fi
    ;;
  *)
    echo "Error: Unsupported archive format: $ARCHIVE" >&2
    exit 1
    ;;
esac

echo "Result  : PASS (archive is intact and readable)"
