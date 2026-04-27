#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib/profile.sh
source "$SCRIPT_DIR/lib/profile.sh"

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <profile>" >&2
  exit 2
fi

load_profile "$1"
ensure_runtime_dirs

printf 'profile=%s\n' "$PROFILE_NAME"
printf 'backend=%s\n' "$BACKEND"
printf 'config=%s\n' "$MHA_CONFIG"

for component in jack mha; do
  file=$(pid_file "$component")
  pid=$(read_pid_file "$file" || true)
  if is_pid_running "$pid"; then
    printf '%s=running pid=%s\n' "$component" "$pid"
  else
    printf '%s=stopped\n' "$component"
  fi
done

if [[ -n "${OUTPUT_FILE:-}" ]]; then
  if [[ -f "$REPO_ROOT/$OUTPUT_FILE" ]]; then
    printf 'output=%s\n' "$OUTPUT_FILE"
  else
    printf 'output=missing %s\n' "$OUTPUT_FILE"
  fi
fi

