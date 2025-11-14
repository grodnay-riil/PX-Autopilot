#!/bin/bash
if [ -z "$PX4_PROJECT_ROOT" ]; then
    echo "Error: PX4_PROJECT_ROOT is not set. Please source scripts/setup.bash first."
    exit 1
fi
cd "$PX4_PROJECT_ROOT"
make skana_jetson_default -j$(nproc) $@
