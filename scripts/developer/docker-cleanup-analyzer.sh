#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: docker-cleanup-analyzer.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  READ-ONLY analyzer reporting reclaimable Docker disk space, stopped
  containers, dangling images, and unused volumes. Never prunes or deletes.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== Docker Resource Cleanup Analyzer (Read-Only) ==="
echo ""

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker CLI is not installed on this system."
  exit 0
fi

if ! docker info >/dev/null 2>&1; then
  echo "Docker daemon is not reachable (not running or insufficient permissions)."
  exit 0
fi

echo "--- Disk Usage Summary ---"
docker system df 2>/dev/null || true
echo ""
echo "--- Stopped Containers ---"
stopped="$(docker ps -a --filter 'status=exited' --format '  {{.ID}}  {{.Names}}  ({{.Image}})' 2>/dev/null || true)"
if [[ -n "$stopped" ]]; then printf '%s\n' "$stopped"; else echo "  None."; fi
echo ""
echo "--- Dangling Images ---"
dangling="$(docker images --filter 'dangling=true' --format '  {{.ID}}  {{.Size}}' 2>/dev/null || true)"
if [[ -n "$dangling" ]]; then printf '%s\n' "$dangling"; else echo "  None."; fi
echo ""
echo "--- Dangling Volumes ---"
vols="$(docker volume ls --filter 'dangling=true' --format '  {{.Name}}' 2>/dev/null || true)"
if [[ -n "$vols" ]]; then printf '%s\n' "$vols"; else echo "  None."; fi
echo ""
echo "Note: Read-only analysis; no containers, images, or volumes were removed."
