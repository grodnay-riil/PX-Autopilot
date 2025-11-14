#!/usr/bin/env bash
# Setup script to be sourced. It resolves its own path, computes the project root,
# exports an environment variable pointing to it, and adds useful subdirectories to PATH.
#
# Usage:
#   source scripts/setup.bash
#   . scripts/setup.bash               # POSIX style
#
# Environment variables set:
#   PX4_PROJECT_ROOT   Absolute path to repository root
#   PX4_SRC_DIR        Alias (for compatibility with existing scripts)
#
# PATH modifications (idempotent):
#   Adds: $PX4_PROJECT_ROOT/scripts and $PX4_PROJECT_ROOT/Tools if not already present
#
# Optional controls (set before sourcing):
#   PX4_SETUP_SKIP_PATH=1   Skip modifying PATH
#
# Notes:
# - Must be sourced (not executed) to affect current shell. The script detects execution and warns.
# - Resolves symlinks to find the real root.
#
# Edge cases handled:
# - Sourced from any working directory
# - Already exported vars (will update if path changed)
# - PATH already contains target directories

# Ensure sourcing
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  echo "[setup.bash] Please source this script, don't execute it: 'source scripts/setup.bash'" >&2
  exit 1
fi

# Resolve script path (follow symlinks)
_script="${BASH_SOURCE[0]}"
while [ -L "$_script" ]; do
  _link_target="$(readlink "$_script")"
  if [[ "$_link_target" == /* ]]; then
    _script="$_link_target"
  else
    _script="$(cd "$(dirname "$_script")" && cd "$(dirname "$_link_target")" && pwd)/$(basename "$_link_target")"
  fi
done
SCRIPT_DIR="$(cd "$(dirname "$_script")" && pwd)"
PX4_PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Export variables
export PX4_PROJECT_ROOT
export PX4_SRC_DIR="${PX4_PROJECT_ROOT}"  # compatibility alias

# Function: idempotent PATH prepend
_add_to_path() {
  local p="$1"
  case ":$PATH:" in
    *":$p:"*) ;; # already present
    *) PATH="$p:$PATH";;
  esac
}

  _add_to_path "${PX4_PROJECT_ROOT}/scripts"
  _add_to_path "${PX4_PROJECT_ROOT}/Tools"
export PATH

  echo "[setup.bash] PX4_PROJECT_ROOT=${PX4_PROJECT_ROOT}" >&2
  echo "[setup.bash] Updated PATH entries (if missing): ${PX4_PROJECT_ROOT}/scripts, ${PX4_PROJECT_ROOT}/Tools" >&2
alias ccd="cd $PX4_PROJECT_ROOT"

# Cleanup function name (optional). We leave helper function unexported.
unset _script _link_target SCRIPT_DIR

export FASTRTPS_DEFAULT_PROFILES_FILE=$PX4_PROJECT_ROOT/ros2ws/DEFAULT_FASTDDS_PROFILES.xml
source $PX4_PROJECT_ROOT/ros2ws/install/setup.bash

