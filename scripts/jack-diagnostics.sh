#!/usr/bin/env bash
set -euo pipefail

PROFILE=${1:-ubuntu-hda-pch}

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"

echo "Profile status"
./scripts/status.sh "$PROFILE"

echo
echo "JACK ports and connections"
jack_lsp -c

echo
echo "openMHA gain"
./scripts/send-command.sh "$PROFILE" "mha.gain.gains?val" || true

echo
echo "Recent JACK log"
profile_log="runtime/logs/${PROFILE}-jack.log"
if [[ -f "$profile_log" ]]; then
  tail -80 "$profile_log"
else
  echo "missing $profile_log"
fi

echo
echo "Recent openMHA stdout log"
mha_stdout="runtime/logs/${PROFILE}-mha.stdout.log"
if [[ -f "$mha_stdout" ]]; then
  tail -80 "$mha_stdout"
else
  echo "missing $mha_stdout"
fi

