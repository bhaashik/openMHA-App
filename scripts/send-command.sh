#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib/profile.sh
source "$SCRIPT_DIR/lib/profile.sh"

if [[ $# -lt 2 ]]; then
  echo "usage: $0 <profile> <openMHA-command...>" >&2
  exit 2
fi

PROFILE=$1
shift
load_profile "$PROFILE"

printf '%s\n' "$*" | nc -w 1 "$MHA_HOST" "$MHA_PORT"

