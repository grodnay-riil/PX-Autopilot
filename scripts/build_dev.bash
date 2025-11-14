#!/usr/bin/env bash
# Build custom ROS2 Foxy PX4 dev image with host user/group mapping.
# Usage:
#   scripts/build_dev.bash                # builds with default tag px4-dev-ros2-foxy-user
#   scripts/build_dev.bash <tag>          # specify custom image tag
#
# Build args passed:
#   HOST_UID=$(id -u) HOST_GID=$(id -g) HOST_USER=$(id -un) HOST_GROUP=$(id -gn)
#
set -euo pipefail

TAG="${1:-px4-dev-ros2-foxy-user}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCKERFILE="${ROOT_DIR}/Dockerfile.ros2_foxy_user"

if [ ! -f "${DOCKERFILE}" ]; then
  echo "Dockerfile not found: ${DOCKERFILE}" >&2
  exit 1
fi

HOST_UID="$(id -u)"
HOST_GID="$(id -g)"
HOST_USER="$(id -un)"
HOST_GROUP="$(id -gn)"

echo "Building image '${TAG}' using ${DOCKERFILE}" >&2

docker build \
  -f "${DOCKERFILE}" \
  --build-arg HOST_UID="${HOST_UID}" \
  --build-arg HOST_GID="${HOST_GID}" \
  --build-arg HOST_USER="${HOST_USER}" \
  --build-arg HOST_GROUP="${HOST_GROUP}" \
  -t "${TAG}" "${ROOT_DIR}"

echo "Image built: ${TAG}" >&2
echo "To use it: PX4_ROS2_DOCKER_IMAGE=${TAG} ./scripts/docker_run_ros2_foxy.sh" >&2
