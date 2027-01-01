#!/usr/bin/env bash
set -euo pipefail

show_help() {
  cat <<'EOF'
Usage: env-inspector.sh [options] [filter]

Options:
  -h, --help      Show this help message and exit
  --show-secrets  Display values of likely sensitive variables (off by default)
  --path          Inspect PATH entries individually and flag missing directories

Description:
  Inspects environment variables safely. Masks values of variables matching
  secret/token/password/key/credential patterns unless --show-secrets is set.
EOF
  exit 0
}

SHOW_SECRETS=false
ONLY_PATH=false
FILTER=""

while (( "$#" )); do
  case "$1" in
    -h|--help) show_help ;;
    --show-secrets) SHOW_SECRETS=true ;;
    --path) ONLY_PATH=true ;;
    -*) echo "Error: Unknown option: $1" >&2; exit 1 ;;
    *)
      if [[ -z "$FILTER" ]]; then
        FILTER="$1"
      else
        echo "Error: Unexpected argument: $1" >&2; exit 1
      fi
      ;;
  esac
  shift
done

if $ONLY_PATH; then
  echo "=== PATH Entries ==="
  IFS=':' read -ra entries <<< "${PATH:-}"
  for entry in "${entries[@]}"; do
    if [[ -d "$entry" ]]; then
      printf '  [OK]      %s\n' "$entry"
    else
      printf '  [MISSING] %s\n' "${entry:-<empty>}"
    fi
  done
  exit 0
fi

echo "=== Environment Variables ==="
is_sensitive() {
  local name="${1^^}"
  [[ "$name" =~ (SECRET|TOKEN|PASS|PWD|API_KEY|APIKEY|PRIVATE_KEY|CREDENTIAL|AUTH|SESSION|COOKIE) ]]
}

while IFS= read -r entry; do
  key="${entry%%=*}"
  val="${entry#*=}"
  if [[ -n "$FILTER" && "${key,,}" != *"${FILTER,,}"* ]]; then
    continue
  fi
  if ! $SHOW_SECRETS && is_sensitive "$key"; then
    printf '  %-28s = <redacted>\n' "$key"
  else
    printf '  %-28s = %s\n' "$key" "$val"
  fi
done < <(env | sort)
