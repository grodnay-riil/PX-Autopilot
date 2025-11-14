#!/usr/bin/env bash
# Run a privileged PX4 + ROS2 Foxy development container (custom user image) with X11 GUI support.
# Renamed from docker_run_ros2_foxy.sh. Backwards compatible env vars.
#
# Default image preference (override in order):
#   PX4_DEV_IMAGE > PX4_ROS2_DOCKER_IMAGE > px4-dev-ros2-foxy-user-local
# Fallback base image (if custom tag missing): px4io/px4-dev-ros2-foxy
#
# Usage:
#   scripts/run_dev.sh                 # interactive shell
#   scripts/run_dev.sh make px4_linux_generic_default -j$(nproc)
#
# Env overrides:
#   PX4_DEV_IMAGE          Custom image tag
#   PX4_SRC_DIR            Project root (auto-detected if unset)
#   PX4_DISABLE_XHOST=1    Skip xhost +local:root for X11
#
set -euo pipefail

# Resolve desired image
IMAGE="${PX4_DEV_IMAGE:-${PX4_ROS2_DOCKER_IMAGE:-px4-dev-ros2-foxy-user-local}}"


SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PX4_SRC_DIR="${PX4_SRC_DIR:-$(realpath "${SCRIPT_DIR}/..")}" # repo root
CCACHE_DIR="${CCACHE_DIR:-${HOME}/.ccache}"
mkdir -p "${CCACHE_DIR}" || true

# X11 access
if [ -n "${DISPLAY:-}" ] && [ "${PX4_DISABLE_XHOST:-0}" != "1" ]; then
  if command -v xhost >/dev/null 2>&1; then
    echo "[run_dev] Allowing local root to access X (xhost +local:root)" >&2
    xhost +local:root >/dev/null || echo "[run_dev] Warning: xhost failed" >&2
  else
    echo "[run_dev] Warning: xhost not installed; GUI may fail" >&2
  fi
fi

# Compose command
if [ $# -gt 0 ]; then
  USER_CMD="$*"
else
  USER_CMD="/bin/bash"
fi

# Note: in-container handling is done later after the setup path is validated.

DOCKER_ARGS=(
  run -it --rm
  --privileged
  # Allow real-time scheduling and unlimited memlock inside the container
  --cap-add=SYS_NICE
  --ulimit memlock=-1:-1
  --ulimit rtprio=99:99
  --network=host
  --user="$(id -u):$(id -g)"
  -w "${PX4_SRC_DIR}"
  --group-add=dialout
  --env DISPLAY="${DISPLAY:-}"
  --env QT_X11_NO_MITSHM=1
  --volume "${PX4_SRC_DIR}:${PX4_SRC_DIR}:rw"
  --volume "${CCACHE_DIR}:${CCACHE_DIR}:rw"
)

[ -n "${DISPLAY:-}" ] && DOCKER_ARGS+=( --volume "/tmp/.X11-unix:/tmp/.X11-unix:rw" )
DOCKER_ARGS+=( --volume "/dev:/dev" )
[ -e /etc/localtime ] && DOCKER_ARGS+=( --volume "/etc/localtime:/etc/localtime:ro" )

DOCKER_ARGS+=( "$IMAGE" )

SETUP_SH_PATH="${PX4_SRC_DIR}/scripts/setup.bash"

# Fail early if the required setup script is missing — you requested it should fail.
if [ ! -f "${SETUP_SH_PATH}" ]; then
  echo "[run_dev] Error: required file '${SETUP_SH_PATH}' not found." >&2
  exit 1
fi

if [ -f /.dockerenv ]; then
  echo "[run_dev] Already in container" >&2
  # Inside container: source setup script and then run the requested command.
  if [ "$USER_CMD" = "/bin/bash" ]; then
    exec bash -lc ". '${SETUP_SH_PATH}'; exec bash"
  else
    exec bash -lc ". '${SETUP_SH_PATH}'; exec ${USER_CMD}"
  fi
fi

if [ "$USER_CMD" = "/bin/bash" ]; then
  # Interactive shell: source setup then start bash
  CONTAINER_CMD=(bash -lc ". '${SETUP_SH_PATH}'; exec bash")
else
  # Non-interactive command: source setup then exec the command
  CONTAINER_CMD=(bash -lc ". '${SETUP_SH_PATH}'; exec ${USER_CMD}")
fi

echo "[run_dev] Using image: $IMAGE" >&2
exec docker "${DOCKER_ARGS[@]}" "${CONTAINER_CMD[@]}"
