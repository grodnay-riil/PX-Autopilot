# Skana Jetson Board

PX4 board for NVIDIA Jetson with hardware interfacing via ROS2.

## Overview

Jetson-based board where all hardware (sensors, actuators) is abstracted through ROS2/DDS topics. Alternatively, an SBG INS can be connected directly via USB for inertial navigation.

## Features

- **ROS2 hardware abstraction**: Sensors and actuators via custom DDS topics
- **Direct SBG INS support**: USB connection @ 921600 baud
- **Realtime scheduling**: SCHED_FIFO priority 50 with memlock
- **External estimator**: Position/attitude via DDS
- **ROS2 workspace**: `ros2ws/` for testing and hardware nodes
- **Helper scripts**: for easy deployment.

## Build & Run

```bash
source scripts/setup.bash
build_dev.bash # Build developer docker
run_dev.bash # Run developer docker
make.bash # Build PX4 firmware
run_skana.bash # Run PX4
```
## Comments and TODOs
Only the direct SBG in INS mode was testded so far.
XRCE DDS agent was executed using docker image which is not included.

## Files

- `boards/skana/jetson/` - Board configuration and startup scripts.
- `boards/skana/jetson/init/rcS.skana` - Main startup script
- `src/modules/uxrce_dds_client/dds_topics.yaml` - Custom DDS topics
- `sbgecom` driver submodule was swallows into the repo and fixed for posix support.

