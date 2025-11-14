#!/usr/bin/env bash
# Run a privileged PX4 + ROS2 Foxy development container with X11 GUI support.
# Image: px4io/px4-dev-ros2-foxy (can override via PX4_ROS2_DOCKER_IMAGE env var)
# This emulates the linux_generic docker_run_privileged alias, adding X forwarding.
#
# Usage:
#   scripts/docker_run_ros2_foxy.sh                 # start interactive bash
#   scripts/docker_run_ros2_foxy.sh "<command>"     # run a command then exit
#
# Environment overrides:
#   PX4_ROS2_DOCKER_IMAGE   (default: px4io/px4-dev-ros2-foxy)
#   PX4_SRC_DIR             (default: repo root resolved from this script)
#   PX4_DISABLE_XHOST       (set to 1 to skip calling xhost +local:root)
#
# Notes:
# - Adds --privileged and --network=host for full device + network access.
# - Mounts /dev for hardware passthrough and grants 'dialout' group for serial.
# - Enables X11 by passing DISPLAY and mounting /tmp/.X11-unix.
# - Uses your UID:GID to avoid root-owned build artifacts.
# - A temporary ccache directory is mounted if present (~/.ccache).
# - SECURITY: xhost +local:root is broad; you can replace with a narrower rule or disable via PX4_DISABLE_XHOST.
#
set -euo pipefail

IMAGE="${PX4_ROS2_DOCKER_IMAGE:-px4io/px4-dev-ros2-foxy}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PX4_SRC_DIR="${PX4_SRC_DIR:-$(realpath "${SCRIPT_DIR}/..")}" # repo root
CCACHE_DIR="${CCACHE_DIR:-${HOME}/.ccache}"

if [ ! -d "${CCACHE_DIR}" ]; then
  mkdir -p "${CCACHE_DIR}" || true
fi

# X11 access (only if DISPLAY is set and not disabled)
if [ -n "${DISPLAY:-}" ] && [ "${PX4_DISABLE_XHOST:-0}" != "1" ]; then
  if command -v xhost >/dev/null 2>&1; then
    echo "Granting local root access to X server (xhost +local:root)" >&2
    xhost +local:root >/dev/null || echo "Warning: xhost command failed" >&2
  else
    echo "Warning: xhost not found; GUI apps may not connect to X" >&2
  fi
fi

# Determine requested command (all args) or fallback to interactive bash.
if [ $# -gt 0 ]; then
  USER_CMD="$*"
else
  USER_CMD="/bin/bash"
fi

# Detect if we are already inside docker (avoid nesting) by checking /.dockerenv
if [ -f /.dockerenv ]; then
  echo "Already inside a container; executing command directly." >&2
  if [ $# -gt 0 ]; then
    exec bash -lc "$USER_CMD"
  else
    exec bash
  fi
fi

# Build docker run arguments.
DOCKER_ARGS=(
  run -it --rm
  --privileged
  --network=host
  --user="$(id -u):$(id -g)"
  -w "${PX4_SRC_DIR}"
  --group-add=dialout
  --env DISPLAY="${DISPLAY:-}"
  --env QT_X11_NO_MITSHM=1
  --volume "${PX4_SRC_DIR}:${PX4_SRC_DIR}:rw"
  --volume "${CCACHE_DIR}:${CCACHE_DIR}:rw"
)

# Mount X11 socket if DISPLAY present
if [ -n "${DISPLAY:-}" ]; then
  DOCKER_ARGS+=( --volume "/tmp/.X11-unix:/tmp/.X11-unix:rw" )
fi

# Forward /dev for device access (serial, etc). Optional; comment out if undesired.
DOCKER_ARGS+=( --volume "/dev:/dev" )

# Extra safety: forward timezone data if present.
[ -e /etc/localtime ] && DOCKER_ARGS+=( --volume "/etc/localtime:/etc/localtime:ro" )

# If Micro XRCE-DDS Agent uses UDP 8888 and you want explicit publish (optional):
# DOCKER_ARGS+=( --publish 8888:8888/udp )

# Append image
DOCKER_ARGS+=( "${IMAGE}" )

# Final command wrapper: ensure user environment (login shell if command provided)
if [ "$USER_CMD" = "/bin/bash" ]; then
  CONTAINER_CMD=(/bin/bash)
else
  CONTAINER_CMD=(bash -lc "$USER_CMD")
fi

echo "Running container: ${IMAGE}" >&2
exec docker "${DOCKER_ARGS[@]}" "${CONTAINER_CMD[@]}"
