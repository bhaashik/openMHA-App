#!/usr/bin/env bash
set -euo pipefail

repo_root() {
  local script_dir
  script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
  printf '%s\n' "$script_dir"
}

load_profile() {
  if [[ $# -ne 1 ]]; then
    echo "usage: load_profile <profile-name-or-path>" >&2
    return 2
  fi

  local root profile_arg profile_path
  root=$(repo_root)
  profile_arg=$1

  if [[ -f "$profile_arg" ]]; then
    profile_path=$profile_arg
  elif [[ -f "$root/profiles/${profile_arg}.env" ]]; then
    profile_path="$root/profiles/${profile_arg}.env"
  else
    echo "profile not found: $profile_arg" >&2
    return 2
  fi

  set -a
  # shellcheck disable=SC1090
  source "$profile_path"
  set +a

  PROFILE_PATH=$profile_path
  REPO_ROOT=$root
}

ensure_runtime_dirs() {
  mkdir -p "$REPO_ROOT/runtime/logs" "$REPO_ROOT/runtime/pids" "$REPO_ROOT/runtime/output"
}

pid_file() {
  printf '%s/runtime/pids/%s.%s.pid\n' "$REPO_ROOT" "$PROFILE_NAME" "$1"
}

is_pid_running() {
  local pid=$1
  [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null
}

read_pid_file() {
  local file=$1
  [[ -f "$file" ]] && sed -n '1p' "$file"
}

