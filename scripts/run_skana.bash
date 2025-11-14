#!/usr/bin/env bash
set -eu

# run_skana.bash
# Start PX4 for skana_jetson_default with realtime scheduling and memory lock.
# This wrapper will:
# - ensure PX4_PROJECT_ROOT is set
# - ensure the build rootfs exists and rcS.skana is present
# - try to raise RLIMIT_MEMLOCK (ulimit -l)
# - optionally apply CAP_IPC_LOCK to the px4 binary (requires sudo)
# - start px4 with SCHED_FIFO at the requested priority using chrt

PX4_PRIO=${PX4_PRIO:-50}          # default realtime priority
PX4_BINARY="../bin/px4"
PX4_ARGS="-s etc/init.d/rcS.skana ../etc -i 0"

if [ -z "${PX4_PROJECT_ROOT:-}" ]; then
	echo "Error: PX4_PROJECT_ROOT is not set. Please source scripts/setup.bash first." >&2
	exit 1
fi

ROOTFS_DIR="$PX4_PROJECT_ROOT/build/skana_jetson_default/rootfs"
mkdir -p "$ROOTFS_DIR"
cd "$ROOTFS_DIR"

# Check that rcS.skana exists
if [ ! -f ../etc/init.d/rcS.skana ]; then
	echo "Error: ../etc/init.d/rcS.skana not found. Build or add startup script under boards/skana/jetson/init/rcS.skana." >&2
	exit 1
fi

# Ensure px4 binary exists
if [ ! -x "$PX4_BINARY" ]; then
	echo "Error: PX4 binary not found or not executable at $PX4_BINARY" >&2
	exit 1
fi

echo "[run_skana] Preparing to start PX4 with SCHED_FIFO priority ${PX4_PRIO} and increased memlock"

# Try to increase RLIMIT_MEMLOCK for this shell (in kB). Many systems require
# root or PAM limits to allow unlimited memlock for non-root users. We attempt
# to set to a large value to let px4 lock memory.
MEMLOCK_KB=65536
current_memlock=$(ulimit -l || true)
if [ "$current_memlock" != "unlimited" ]; then
	echo "[run_skana] current memlock (KB): $current_memlock -> trying to set $MEMLOCK_KB"
	ulimit -l $MEMLOCK_KB || echo "[run_skana] WARNING: could not increase RLIMIT_MEMLOCK (requires privileged limits)."
else
	echo "[run_skana] memlock is already unlimited"
fi

# Recommend setting CAP_IPC_LOCK on the px4 binary so it can call mlockall without root.
if command -v getcap >/dev/null 2>&1 && command -v setcap >/dev/null 2>&1; then
	caps=$(getcap "$PX4_BINARY" 2>/dev/null || true)
	if [[ "$caps" != *"cap_ipc_lock"* ]]; then
		echo "[run_skana] px4 binary does not have cap_ipc_lock. Trying to set it with sudo setcap cap_ipc_lock=ep $PX4_BINARY"
		if sudo -n true 2>/dev/null; then
			sudo setcap cap_ipc_lock=ep "$PX4_BINARY" || echo "[run_skana] WARNING: sudo setcap failed"
		else
			echo "[run_skana] Note: cannot run sudo without password; to allow px4 to lock memory without sudo run: sudo setcap cap_ipc_lock=ep $PX4_BINARY"
		fi
	else
		echo "[run_skana] px4 binary already has cap_ipc_lock"
	fi
fi

# Use chrt to run px4 under SCHED_FIFO with requested priority.
# If the current user cannot set RT scheduling, the command will fail unless
# run with sudo. We try to run without sudo first and fall back to sudo if needed.

run_cmd=("chrt" "-f" "$PX4_PRIO" -- "$PX4_BINARY" $PX4_ARGS)

echo "[run_skana] Starting: ${run_cmd[*]}"

if command -v chrt >/dev/null 2>&1; then
	# Try to exec without sudo
	if chrt -p $$ >/dev/null 2>&1; then
		# We can query chrt; try starting directly
		exec chrt -f "$PX4_PRIO" "$PX4_BINARY" $PX4_ARGS
	else
		echo "[run_skana] chrt available but setting policy requires privileges; trying with sudo"
		exec sudo chrt -f "$PX4_PRIO" "$PX4_BINARY" $PX4_ARGS
	fi
else
	echo "[run_skana] chrt not available; starting px4 without explicit realtime scheduling"
	exec "$PX4_BINARY" $PX4_ARGS
fi

