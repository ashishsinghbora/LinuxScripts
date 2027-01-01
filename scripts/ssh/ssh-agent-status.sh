#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: ssh-agent-status.sh [options]

Options:
  -h, --help   Show this help message and exit

Description:
  Read-only inspector for ssh-agent: reports SSH_AUTH_SOCK path/permissions,
  running agent PID, and loaded key fingerprints via ssh-add -l.
  Never adds or removes keys.
EOF
  exit 0
}

for arg in "$@"; do
  case "$arg" in
    -h|--help) show_help ;;
    *) echo "Error: Unknown option: $arg" >&2; exit 1 ;;
  esac
done

echo "=== SSH Agent Status (Read-Only) ==="
echo ""

if [[ -n "${SSH_AGENT_PID:-}" ]]; then
  if kill -0 "$SSH_AGENT_PID" 2>/dev/null; then
    echo "Agent PID    : $SSH_AGENT_PID (running)"
  else
    echo "Agent PID    : $SSH_AGENT_PID (stale; not running)"
  fi
else
  echo "Agent PID    : not set in environment"
fi

if [[ -n "${SSH_AUTH_SOCK:-}" ]]; then
  if [[ -S "$SSH_AUTH_SOCK" ]]; then
    if stat -c '%a' "$SSH_AUTH_SOCK" >/dev/null 2>&1; then
      mode="$(stat -c '%a' "$SSH_AUTH_SOCK")"
      echo "Auth Socket  : $SSH_AUTH_SOCK (mode=$mode)"
    else
      echo "Auth Socket  : $SSH_AUTH_SOCK (present)"
    fi
  else
    echo "Auth Socket  : $SSH_AUTH_SOCK (missing or not a socket)"
  fi
else
  echo "Auth Socket  : unset"
fi

echo ""
echo "Loaded keys:"
if ! command -v ssh-add >/dev/null 2>&1; then
  echo "  'ssh-add' command not installed."
  exit 0
fi

rc=0
out="$(ssh-add -l 2>&1)" || rc=$?
case "$rc" in
  0)
    printf '%s\n' "$out" | sed 's/^/  /'
    ;;
  1)
    echo "  No identities currently loaded."
    ;;
  *)
    echo "  Could not contact ssh-agent: $out"
    ;;
esac
