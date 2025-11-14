#!/bin/sh
# Wrapper to launch PX4 for skana_jetson_default with proper PATH and symlinks
# Usage: Tools/run_skana_jetson.sh [px4 args]
# Example: Tools/run_skana_jetson.sh -d

set -e
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
BUILD_DIR="$SCRIPT_DIR/../build/skana_jetson_default"
BIN_DIR="$BUILD_DIR/bin"
ROOTFS_DIR="$BUILD_DIR/rootfs"
PX4_BIN="$BIN_DIR/px4"

if [ ! -x "$PX4_BIN" ]; then
  echo "PX4 binary not found at $PX4_BIN. Build first: make skana_jetson_default" >&2
  exit 1
fi

# Ensure rootfs exists
mkdir -p "$ROOTFS_DIR"

# Create/refresh symlinks (drop px4- prefix)
for f in "$BIN_DIR"/px4-*; do
  [ -f "$f" ] || continue
  base=$(basename "$f")
  plain=${base#px4-}
  ln -sf "../bin/$base" "$ROOTFS_DIR/$plain"
done

# Prepend rootfs and bin to PATH for command resolution (ver, mavlink, etc.)
export PATH="$ROOTFS_DIR:$BIN_DIR:$PATH"

# If first arg is not -s and no custom script given, let px4 use embedded rcS
exec "$PX4_BIN" "$@"
