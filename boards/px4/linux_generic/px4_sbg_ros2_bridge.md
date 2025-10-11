# ROS 2 SBG → PX4 Bridge (Two Scenarios)

These sketches show a **uniform ROS 2 pipeline** that works for both **SBG hardware** and **simulation**, and how it feeds **PX4** via the microRTPS bridge (`px4_msgs` on `/fmu/*/in`).
Each diagram names the **modules/steps on the arrows** (conversion, fusion, timing, etc.).

---

## Scenario A — INS Replacement (external estimator drives PX4)

**Idea:** Use SBG’s INS outputs (or sim odometry) and publish *fused* PX4 topics. EKF2 is disabled in PX4.

```mermaid
graph TD
    subgraph ROS2_Side["ROS 2 side (SBG or Simulation)"]
        S1["SBG ROS2 Driver<br/>• /imu/data (sensor_msgs/Imu)<br/>• /imu/odometry (nav_msgs/Odometry) or /sbg/ekf_nav<br/>• /imu/nav_sat_fix (sensor_msgs/NavSatFix)<br/>• /sbg status flags"]
        S2["Your Shim Node<br/>(rclcpp/rclpy)"]
    end

    subgraph ShimOps["Shim processing"]
        O1["tf2 ENU/FLU → NED/FRD<br/>(orientation & vectors)"]
        O2["Timestamp mapping<br/>SBG/ROS time → PX4 HRT (timestamp_sample)"]
        O3["Rates & validity<br/>throttle, set xy/z & v_xy/v_z valid"]
        O4["Health mapping<br/>SBG status → estimator_status flags/accuracies"]
    end

    subgraph RTPS["PX4 bridge (microRTPS/UXRCE-DDS)"]
        B1["Publish px4_msgs to /fmu/*/in<br/>• VehicleAttitude<br/>• VehicleLocalPosition<br/>• VehicleGlobalPosition (if missions)<br/>• EstimatorStatus"]
    end

    subgraph PX4_Core["PX4 Core (EKF2 disabled)"]
        P1["mc_att_control"]
        P2["mc_pos_control"]
        P3["navigator"]
        P4["commander"]
        P5["VehicleAngularVelocity<br/>(if gyro from onboard driver)"]
    end

    S1 -->|/imu/*, /odom, /fix| S2
    S2 --> O1
    O1 --> O2
    O2 --> O3
    O3 --> O4
    O4 --> B1
    B1 -->|/fmu/vehicle_attitude/in| P1
    B1 -->|/fmu/vehicle_local_position/in| P2
    B1 -->|"/fmu/vehicle_global_position/in (optional)"| P3
    B1 -->|/fmu/estimator_status/in| P4

    %% Note on body rates

    S1 -->|"/imu/data (angular velocity)"| P5
    P5 -->|vehicle_angular_velocity| P1
```

**Key points**
- The **shim** converts frames with **tf2**, stamps with **device/ROS time → PX4 HRT**, and sets **validity flags**.
- PX4 needs **body rates**. Keep the PX4 IMU path (onboard gyro driver) **or** extend the shim to also publish `/fmu/vehicle_angular_velocity/in` (px4_msgs) from SBG rates.
- Missions require `VehicleGlobalPosition` (lat/lon/alt). Local-only modes can run on `VehicleLocalPosition`.

---

## Scenario B — Sensor Feeding (EKF2 fuses)

**Idea:** Use SBG (or sim) as *sensor sources* and let **EKF2** in PX4 do the fusion.

```mermaid
graph TD
    subgraph ROS2_Side["ROS 2 side (SBG or Simulation)"]
        R1["SBG ROS2 Driver<br/>• /imu/data (sensor_msgs/Imu)<br/>• /imu/nav_sat_fix (NavSatFix)<br/>• /imu/velocity (TwistStamped) / odom<br/>• /sbg status"]
        R2["Sensor Shim Node"]
    end

    subgraph ShimOps2["Shim processing"]
        Q1["tf2 ENU/FLU → NED/FRD<br/>for accel/gyro/mag/GNSS"]
        Q2["Timestamp mapping<br/>device/ROS → PX4 HRT"]
        Q3["Rate shaping & covariance<br/>fill fields, keep steady cadence"]
    end

    subgraph RTPS2["PX4 bridge (microRTPS/UXRCE-DDS)"]
        T1["Publish px4_msgs to /fmu/*/in<br/>• sensor_gyro<br/>• sensor_accel<br/>• sensor_mag (optional)<br/>• sensor_gps"]
    end

    subgraph PX4_Core2["PX4 Core (EKF2 enabled)"]
        V1["sensors (selection/voting, scaling, rotation)"]
        V2["VehicleAngularVelocity (from sensor_gyro)"]
        V3["EKF2 (multi-sensor fusion)"]
        W1["mc_att_control"]
        W2["mc_pos_control"]
        W3["navigator"]
        W4["commander"]
    end

    R1 --> R2
    R2 --> Q1
    Q1 --> Q2
    Q2 --> Q3
    Q3 --> T1

    T1 -->|sensor_* /in| V1
    V1 --> V2
    V1 --> V3
    V2 -->|vehicle_angular_velocity| W1
    V3 -->|vehicle_attitude| W1
    V3 -->|vehicle_local_position| W2
    V3 -->|vehicle_global_position| W3
    V3 -->|estimator_status| W4
```

**Key points**
- This mirrors a typical **hardware → EKF2** pipeline; it also works in simulation if you generate the same standard ROS topics.
- Keep **steady IMU cadence**; PX4’s validator times out if samples arrive too sparsely or bursty.
- You can publish **only the sensors you actually use** (e.g., IMU+GPS). Mag/Baro are optional if EKF2 params disable them.

---

## Practical Notes & Rates

- **INS replacement (A)**:
  - Publish: `VehicleAttitude` (≥30–50 Hz), `VehicleLocalPosition` (≥10 Hz with vx/vy/vz), `EstimatorStatus` (5–10 Hz), and `VehicleGlobalPosition` (5–10 Hz if missions).
  - Provide body rates via the onboard IMU driver or add `/fmu/vehicle_angular_velocity/in`.
- **Sensor feeding (B)**:
  - Publish: `sensor_gyro` (≥50 Hz), `sensor_accel` (≥50 Hz), `sensor_gps` (≥5–10 Hz), and optionally `sensor_mag`/`sensor_baro`.
  - EKF2 will publish `vehicle_*` and `estimator_status`.

- **Time sync:** Prefer **device-stamped** times mapped to **PX4 HRT** (offset/PLL).
- **Frames:** Use **tf2** for ENU/FLU → NED/FRD; keep yaw consistent.
- **Health:** Map SBG status → `EstimatorStatus` so **commander** gates work as intended.

---

© 2025 — PX4 / SBG ROS 2 Bridge Notes
