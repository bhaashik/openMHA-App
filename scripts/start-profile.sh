#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib/profile.sh
source "$SCRIPT_DIR/lib/profile.sh"

usage() {
  echo "usage: $0 <profile> [--foreground]"
}

if [[ $# -lt 1 ]]; then
  usage >&2
  exit 2
fi

PROFILE=$1
FOREGROUND=${2:-}
load_profile "$PROFILE"
ensure_runtime_dirs

cd "$REPO_ROOT"

case "$BACKEND" in
  file)
    rm -f "${OUTPUT_FILE:-runtime/output/${PROFILE_NAME}-out.wav}"
    if [[ "$FOREGROUND" == "--foreground" ]]; then
      exec mha "?read:${MHA_CONFIG}" cmd=start cmd=quit
    fi
    mha --log="$MHA_LOG" "?read:${MHA_CONFIG}" cmd=start cmd=quit
    ;;

  jack-dummy)
    jack_pid_file=$(pid_file jack)
    mha_pid_file=$(pid_file mha)
    jack_pid=$(read_pid_file "$jack_pid_file" || true)
    mha_pid=$(read_pid_file "$mha_pid_file" || true)

    if is_pid_running "$jack_pid" || is_pid_running "$mha_pid"; then
      echo "profile already appears to be running: $PROFILE_NAME" >&2
      exit 1
    fi

    setsid jackd --realtime -d "${JACK_DRIVER:-dummy}" -r "$SAMPLE_RATE" -p "$FRAGMENT_SIZE" >"$JACK_LOG" 2>&1 &
    echo $! > "$jack_pid_file"
    sleep 2
    jack_pid=$(read_pid_file "$jack_pid_file" || true)
    if ! is_pid_running "$jack_pid"; then
      rm -f "$jack_pid_file"
      echo "JACK failed to start for profile: $PROFILE_NAME" >&2
      echo "see log: $JACK_LOG" >&2
      exit 1
    fi

    setsid mha --interface="$MHA_HOST" --port="$MHA_PORT" --log="$MHA_LOG" "?read:${MHA_CONFIG}" cmd=start >"$REPO_ROOT/runtime/logs/${PROFILE_NAME}-mha.stdout.log" 2>&1 &
    echo $! > "$mha_pid_file"
    sleep 1
    mha_pid=$(read_pid_file "$mha_pid_file" || true)
    if ! is_pid_running "$mha_pid"; then
      rm -f "$mha_pid_file"
      kill "$jack_pid" 2>/dev/null || true
      rm -f "$jack_pid_file"
      echo "openMHA failed to start for profile: $PROFILE_NAME" >&2
      echo "see log: $REPO_ROOT/runtime/logs/${PROFILE_NAME}-mha.stdout.log" >&2
      exit 1
    fi
    ;;

  jack-alsa)
    jack_pid_file=$(pid_file jack)
    mha_pid_file=$(pid_file mha)
    jack_pid=$(read_pid_file "$jack_pid_file" || true)
    mha_pid=$(read_pid_file "$mha_pid_file" || true)

    if is_pid_running "$jack_pid" || is_pid_running "$mha_pid"; then
      echo "profile already appears to be running: $PROFILE_NAME" >&2
      exit 1
    fi

    jack_realtime_arg="--realtime"
    if [[ "${JACK_REALTIME:-yes}" == "no" ]]; then
      jack_realtime_arg="--no-realtime"
    fi

    setsid jackd "$jack_realtime_arg" -d alsa -d "hw:${SOUND_DEVICE},${SOUND_STREAM:-0}" -r "$SAMPLE_RATE" -p "$FRAGMENT_SIZE" -n "$PERIODS" ${JACK_EXTRA_ARGS:-} >"$JACK_LOG" 2>&1 &
    echo $! > "$jack_pid_file"
    sleep 2
    jack_pid=$(read_pid_file "$jack_pid_file" || true)
    if ! is_pid_running "$jack_pid"; then
      rm -f "$jack_pid_file"
      echo "JACK failed to start for profile: $PROFILE_NAME" >&2
      echo "see log: $JACK_LOG" >&2
      exit 1
    fi

    setsid mha --interface="$MHA_HOST" --port="$MHA_PORT" --log="$MHA_LOG" "?read:${MHA_CONFIG}" cmd=start >"$REPO_ROOT/runtime/logs/${PROFILE_NAME}-mha.stdout.log" 2>&1 &
    echo $! > "$mha_pid_file"
    sleep 1
    mha_pid=$(read_pid_file "$mha_pid_file" || true)
    if ! is_pid_running "$mha_pid"; then
      rm -f "$mha_pid_file"
      kill "$jack_pid" 2>/dev/null || true
      rm -f "$jack_pid_file"
      echo "openMHA failed to start for profile: $PROFILE_NAME" >&2
      echo "see log: $REPO_ROOT/runtime/logs/${PROFILE_NAME}-mha.stdout.log" >&2
      exit 1
    fi
    ;;

  alsa)
    mha_pid_file=$(pid_file mha)
    mha_pid=$(read_pid_file "$mha_pid_file" || true)
    if is_pid_running "$mha_pid"; then
      echo "profile already appears to be running: $PROFILE_NAME" >&2
      exit 1
    fi
    setsid mha --interface="$MHA_HOST" --port="$MHA_PORT" --log="$MHA_LOG" "?read:${MHA_CONFIG}" cmd=start >"$REPO_ROOT/runtime/logs/${PROFILE_NAME}-mha.stdout.log" 2>&1 &
    echo $! > "$mha_pid_file"
    ;;

  *)
    echo "unsupported backend: $BACKEND" >&2
    exit 2
    ;;
esac

echo "started profile: $PROFILE_NAME"
