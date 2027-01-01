#!/usr/bin/env bash
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
exec "$REPO_ROOT/scripts/maintenance/cleanup-cache.sh" "$@"
