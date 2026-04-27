#!/usr/bin/env bash
set -euo pipefail

PROFILE=${1:-ubuntu-hda-pch}

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

safe_gain() {
  ./scripts/send-command.sh "$PROFILE" "mha.gain.gains=[-60 -60]" >/dev/null
}

cleanup() {
  safe_gain 2>/dev/null || true
  ./scripts/stop-profile.sh "$PROFILE" >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "Starting $PROFILE at muted-safe gain."
./scripts/start-profile.sh "$PROFILE"
safe_gain
./scripts/status.sh "$PROFILE"

echo
echo "Current gain:"
./scripts/send-command.sh "$PROFILE" "mha.gain.gains?val"

echo
echo "For a gentle live test, run one of these in another terminal:"
echo "./scripts/send-command.sh $PROFILE \"mha.gain.gains=[-45 -45]\""
echo "./scripts/send-command.sh $PROFILE \"mha.gain.gains=[-40 -40]\""
echo
echo "Press Enter here to restore safe gain and stop."
read -r _

