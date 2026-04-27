#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

log() {
  printf '\n== %s ==\n' "$1"
}

cleanup() {
  ./scripts/stop-profile.sh ubuntu-jack-dummy >/dev/null 2>&1 || true
}
trap cleanup EXIT

log "File processing profile"
./scripts/start-profile.sh ubuntu-file
test -s runtime/output/ubuntu-file-gain-out.wav
file runtime/output/ubuntu-file-gain-out.wav

log "JACK dummy live-control profile"
./scripts/stop-profile.sh ubuntu-jack-dummy >/dev/null 2>&1 || true
./scripts/start-profile.sh ubuntu-jack-dummy
./scripts/status.sh ubuntu-jack-dummy

log "Query current gain"
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains?val"

log "Change gain"
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains=[-30 -30]"
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains?val"

log "Restore muted-safe gain"
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains=[-60 -60]"
./scripts/send-command.sh ubuntu-jack-dummy "mha.gain.gains?val"

log "Stop live-control profile"
./scripts/stop-profile.sh ubuntu-jack-dummy

log "Local smoke test complete"

