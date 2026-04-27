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

stop_component() {
  local name file pid
  name=$1
  file=$(pid_file "$name")
  pid=$(read_pid_file "$file" || true)

  if is_pid_running "$pid"; then
    kill "$pid" 2>/dev/null || true
    sleep 1
  fi

  if is_pid_running "$pid"; then
    kill -9 "$pid" 2>/dev/null || true
  fi

  rm -f "$file"
}

stop_component mha
stop_component jack

echo "stopped profile: $PROFILE_NAME"

