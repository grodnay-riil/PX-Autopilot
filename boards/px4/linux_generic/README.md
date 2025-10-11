# PX4 on Generic Linux (linux_generic)

PX4 can run directly on a standard Linux machine (x86_64/arm64). This target is useful when sensors are provided by an external INS (e.g., SBG) over serial, or where raw sensors/estimates are injected from ROS 2 over DDS.
This board uses the POSIX runtime with a dedicated startup script:

- Startup script: `ROMFS/px4fmu_common/init.d-posix/rcS.linux_generic`
- Board config: `boards/px4/linux_generic/default.px4board`
## Theory of Operation

PX4 control system need 5 uorb topics to operate:
- vehicle_angular_velocity
- vehicle_attitude
- vehicle_local_position
- vehicle_global_position (if missions are used)
- estimator_status (optional, but recommended for better state monitoring)


## Standard Features

- Runs PX4 core modules (commander, navigator, mavlink, logging) on Linux
- Optional SBG Systems `sbgecom` INS driver (serial)
- Micro XRCE-DDS client to bridge PX4 uORB ↔ ROS 2 `px4_msgs` over UDP
- MAVLink UDP for GCS integration

## Hardware integration

- Outbound actuator topics (DDS) for external actuators or offboard control
- Supports two runtime modes via topic selection or using SBG INS:
  - External Estimator
  - Sensors-only (with internal estimator: EKF2 ON)

## Requirements

- Docker (recommended) or a properly provisioned local toolchain for building PX4
- Micro XRCE-DDS Agent running on your host/network (default UDP port 8888) for ROS2/DDS interface
- For SBG INS (optional): a device like `SBG ELLIPSE` connected via serial `/dev/ttyUSB*` or `UDP`

## Build (Docker)

Use the provided helper to build within the official PX4 image (runs as your user):

```bash
./Tools/docker_run.sh 'make px4_linux_generic_default -j$(nproc)'
```

## Run (Docker, full device/network access)
We cannot use PX4 with the linux_generic startup script, because we need additional privileges.

First make sure your user is in dialup group. If not:

```bash
sudo usermod -a -G dialout $USER
newgrp dialout
```

Grab the correct docker image name and PX4 source dir, and create an alias, by running:

```bash
source Tools/docker_run.sh
echo "PX4_DOCKER_REPO is now: $PX4_DOCKER_REPO"
echo "SRC_DIR is now: $SRC_DIR"
alias docker_run_privileged='docker run -it --rm --privileged --network=host \
  --user="$(id -u):$(id -g)" \
  -w $SRC_DIR \
  --group-add=dialout \
  --volume=$SRC_DIR:$SRC_DIR:rw \
  $PX4_DOCKER_REPO'
```

Then run PX4 (default configuration: sbg external. Other configuration are discussed later) with:

```bash
 docker_run_privileged bash -lc 'cd build/px4_linux_generic_default && ./bin/px4 -s etc/init.d-posix/rcS.linux_generic'
```


## ROS 2 / DDS Integration

PX4’s Micro XRCE-DDS client bridges uORB with ROS 2 `px4_msgs` topics.

Start a Micro XRCE-DDS Agent on your machine and ensure UDP port 8888 is reachable. ROS 2 nodes can then publish/subscribe to the `/fmu/*` topics.

### Outbound topics (PX4 → ROS 2)

In addition to PX4's defaults:

- Actuators: `/fmu/out/actuator_motors`, `/fmu/out/actuator_servos`, `/fmu/out/actuator_outputs`

See `src/modules/uxrce_dds_client/dds_topics.yaml` for the full list.

### Inbound topics (ROS 2 → PX4)

Two usage patterns are supported. Use one at a time.

1. External Estimator (EKF2 OFF)

   - Set `EKF2_EN = 0`
   - Publish:
     - `/fmu/in/vehicle_attitude` (VehicleAttitude)
     - `/fmu/in/vehicle_angular_velocity` (VehicleAngularVelocity)
     - `/fmu/in/vehicle_local_position` (VehicleLocalPosition)
     - `/fmu/in/vehicle_global_position` (VehicleGlobalPosition)
     - Optional: `/fmu/in/estimator_status` (EstimatorStatus)

2. Sensors-only (EKF2 ON)

   - Set `EKF2_EN = 1`
   - Publish raw sensors:
     - `/fmu/in/vehicle_imu` (VehicleImu)
     - `/fmu/in/vehicle_magnetometer` (VehicleMagnetometer)
     - `/fmu/in/vehicle_gps_position` (SensorGps)
     - `/fmu/in/vehicle_air_data` (VehicleAirData)

ROS 2 QoS: Use SensorData QoS and ensure timestamps are in PX4 timebase or offset appropriately.

## SBG INS (optional)

If you prefer SBG as the data source instead of ROS 2 injection, the startup script can auto-start the SBG driver when the device exists. Control this with `PX4_SBG_ENABLE`:

- `PX4_SBG_ENABLE=1`: start SBG (default behavior)
- `PX4_SBG_ENABLE=0`: do not start SBG

Environment overrides (export before starting PX4):

- `PX4_SBG_DEV` (default `/dev/ttyUSB0`)
- `PX4_SBG_BAUD` (default `921600`)
- `PX4_SBG_MODE` (default `2`, INS mode)
- `PX4_SBG_CONFIGURE_EN` (default `1`, configure device on startup. config file: `ROMFS/px4fmu_common/sbg_ecom.conf`. Must rebuild for changes to take effect.)

If running in INS mode and feeding attitude/position from SBG, disable EKF2 (`EKF2_EN=0`).

## Recommended update rates (ROS and SBG)

These rates keep the control loop and estimator well-behaved. Lower values may work.

- External Estimator mode (EKF2 OFF, publish states):
  - `/fmu/in/vehicle_attitude`: 100–200 Hz (min 50 Hz)
  - `/fmu/in/vehicle_angular_velocity`: 100–200 Hz (min 50 Hz)
  - `/fmu/in/vehicle_local_position`: 20–50 Hz (min 10 Hz)
  - `/fmu/in/vehicle_global_position`: 5–10 Hz (min 1 Hz)
  - `/fmu/in/estimator_status`: 1–5 Hz

- Sensors-only mode (EKF2 ON, publish raw sensors):
  - `/fmu/in/vehicle_imu`: 100–400 Hz (min 100 Hz)
  - `/fmu/in/vehicle_magnetometer`: 20–50 Hz (min 10 Hz)
  - `/fmu/in/vehicle_gps_position` (SensorGps): 5–10 Hz (min 1 Hz)
  - `/fmu/in/vehicle_air_data`: 20–50 Hz (min 10 Hz)
  - Timing: keep IMU timestamp skew < ~5 ms; keep drift small (enable time sync if needed).

- SBG ECom (when using `sbgecom`): configure the device to output approximately:
  - IMU Short(accel/gyro): 100 Hz
  - Magnetometer: 25 Hz
  - Baro/Air data: TBD Hz
  - GNSS: "on new message" (typically 5–10 Hz)
  - INS QUT, NAV, VEL (only if EKF2 is OFF): 50 Hz for local position

Outbound actuator topics (PX4 → ROS 2) are configured around boat-friendly rates:

- `/fmu/out/actuator_motors`: 50 Hz
- `/fmu/out/actuator_servos`: 20 Hz
- `/fmu/out/actuator_outputs`: 50 Hz

## Configuration

You can set or override parameters at startup using environment variables:

- Export `PX4_PARAM_<NAME>=<VALUE>` to set parameter `<NAME>`.
  - Example: `PX4_PARAM_EKF2_EN=0` to disable EKF2 for external estimator mode.

Common env vars:

- `PX4_UXRCE_DDS_PORT` (default `8888`)
- `PX4_MAVLINK_UDP_PORT` (default `14560`)
- `ROS_DOMAIN_ID` (sets `UXRCE_DDS_DOM_ID`)


## Using UDP SBG with a pseudo-serial (socat)

Some SBG devices stream over UDP. Until native UDP is supported in the PX4 SBG driver, you can bridge UDP to a pseudo-serial device with `socat` and point PX4 to that PTY.

Prerequisites:

- Install socat on the host: `sudo apt install socat`
- Ensure your user is in the `dialout` group (see prerequisites section above)

Example (device at 192.168.1.50:56000):

```bash
# Create UDP to pseudo-serial bridge (requires sudo for /dev access)
sudo socat -d -d \
  pty,raw,echo=0,link=/dev/ttySBG,mode=660,group=dialout \
  udp:192.168.1.50:56000
```

Notes:

- This creates `/dev/ttySBG` that carries the UDP datagrams as a byte stream.
- The `mode=660,group=dialout` ensures your user can access the device.
- If you must bind a specific local port, use:

  ```bash
  sudo socat -d -d \
    pty,raw,echo=0,link=/dev/ttySBG,mode=660,group=dialout \
    UDP4-DATAGRAM:192.168.1.50:56000,bind=0.0.0.0:56001
  ```

- Verify traffic (run in another terminal):

  ```bash
  cat /dev/ttySBG | hexdump -C | head
  ```
## Running PX4 with different configurations
Ros2/DDS injection with EKF2 ON (sensors-only mode):
```bash
 docker_run_privileged bash -lc '\
  export PX4_PARAM_EKF2_EN=1; \
  export PX4_PARAM_SBG_ENABLE=0; \
  cd build/px4_linux_generic_default && ./bin/px4 -s etc/init.d-posix/rcS.linux_generic'
```

Ros2/DDS injection with EKF2 OFF (external estimator mode):
```bash
 docker_run_privileged bash -lc '\
  export PX4_PARAM_EKF2_EN=0; \
  export PX4_PARAM_SBG_ENABLE=0; \
  cd build/px4_linux_generic_default && ./bin/px4 -s etc/init.d-posix/rcS.linux_generic'
```

SBG INS (EKF2 OFF, external estimator mode):
```bash
docker_run_privileged bash -lc '\
  export PX4_PARAM_EKF2_EN=0; \
  export PX4_PARAM_SBG_ENABLE=1; \
  export PX4_SBG_MODE=2; \
  cd build/px4_linux_generic_default && ./bin/px4 -s etc/init.d-posix/rcS.linux_generic'
```
SBG INS (EKF2 ON, sensors with GNSS only mode):
```bash
docker_run_privileged bash -lc '\
  export PX4_PARAM_EKF2_EN=1; \
  export PX4_PARAM_SBG_ENABLE=1; \
  export PX4_SBG_MODE=1; \
  cd build/px4_linux_generic_default && ./bin/px4 -s etc/init.d-posix/rcS.linux_generic'
```

## TODO

- Add native SBG UDP support in `sbgecom`:
  - Accept a URL-style device (e.g., `udp://192.168.1.50:56000`) or parameters (e.g., `SBG_UDP_IP`, `SBG_UDP_PORT`)
- Add real-time priority support:
  - Document `chrt` usage for SCHED_FIFO scheduling
  - Consider `setcap` for capability-based RT access
  - Add container RT privilege options (`--cap-add=sys_nice`, etc.)
  - This seems to work:
```bash
  docker run -it --rm \
  --privileged --network=host --cap-add=sys_nice \
  --ulimit rtprio=99 --ulimit memlock=-1 \
  --user="$(id -u):$(id -g)" \
  -w "$SRC_DIR" --group-add=dialout \
  -v "$SRC_DIR:$SRC_DIR:rw" \
  "$PX4_DOCKER_REPO" \
  bash -lc 'ulimit -l unlimited; cd build/px4_linux_generic_default && chrt -f 90 ./bin/px4 -s etc/init.d-posix/rcS.linux_generic'
```
