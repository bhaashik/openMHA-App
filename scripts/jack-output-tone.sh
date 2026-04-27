#!/usr/bin/env bash
set -euo pipefail

SECONDS_TO_RUN=${1:-5}

echo "Starting JACK metronome tone for ${SECONDS_TO_RUN}s."
echo "If headphones are routed through JACK playback, you should hear periodic clicks."

jack_metro --bpm 120 > /tmp/openmha-jack-metro.log 2>&1 &
metro_pid=$!

cleanup() {
  kill "$metro_pid" 2>/dev/null || true
}
trap cleanup EXIT

sleep 0.5

if jack_lsp | grep -q '^metro:120_bpm$'; then
  jack_connect metro:120_bpm system:playback_1 2>/dev/null || true
  jack_connect metro:120_bpm system:playback_2 2>/dev/null || true
else
  echo "Could not find metro JACK port. Available ports:"
  jack_lsp
  exit 1
fi

sleep "$SECONDS_TO_RUN"

