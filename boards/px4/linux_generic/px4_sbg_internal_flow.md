# PX4 SBG Driver Data Flow Sketches (INS and Sensor Modes)

These diagrams show the internal **uORB data flow and PX4 modules** for the SBG serial driver (`sbgecom`) in the two operating modes.

---

## Scenario A — INS Mode (`SBG_MODE=INS`, typically `EKF2_EN=0`)

```mermaid
graph TD
    subgraph SBG_Device["SBG (Serial / sbgECom logs)"]
        A1[IMU_SHORT] -->|ΔAngle, ΔVel| B1[sbgecom driver]
        A2[MAG] --> B1
        A3[EKF_QUAT & EKF_NAV] --> B1
        A4[GNSS POS/VEL/HDT] --> B1
    end

    subgraph PX4_Core["PX4 Core (INS Mode)"]
        B1 -->|sensor_gyro| C1[VehicleAngularVelocity]
        B1 -->|sensor_accel| C2[sensors]
        B1 -->|sensor_mag| C3[sensors]
        B1 -->|vehicle_attitude| D1[mc_att_control]
        B1 -->|vehicle_local_position| D2[mc_pos_control]
        B1 -->|vehicle_global_position| D3[navigator]
        B1 -->|estimator_status| D4[commander]
        C1 -->|vehicle_angular_velocity| D1
    end

    D1 -->|attitude control| E1[logger / MAVLink / QGC]
    D2 -->|position control| E1
    D3 -->|missions / point nav| E1
    D4 -->|prearm / health checks| E1
```

---

## Scenario B — Sensor Mode (`SBG_MODE=SENSOR` or `GNSS`, `EKF2_EN=1`)

```mermaid
graph TD
    subgraph SBG_Device["SBG (Serial / sbgECom logs)"]
        A1[IMU_SHORT] -->|ΔAngle, ΔVel| B1[sbgecom driver]
        A2[MAG] --> B1
        A3[GNSS POS/VEL/HDT] --> B1
    end

    subgraph PX4_Core["PX4 Core (Sensor Mode)"]
        B1 -->|sensor_gyro| C1[VehicleAngularVelocity]
        B1 -->|sensor_accel| C2[sensors]
        B1 -->|sensor_mag| C3[sensors]
        B1 -->|sensor_gps| C4[sensors]

        C2 --> D1[EKF2]
        C3 --> D1
        C4 --> D1
        C1 -->|vehicle_angular_velocity| D1
    end

    subgraph EstimatorOutputs["EKF2 Outputs"]
        D1 -->|vehicle_attitude| E1[mc_att_control]
        D1 -->|vehicle_local_position| E2[mc_pos_control]
        D1 -->|vehicle_global_position| E3[navigator]
        D1 -->|estimator_status| E4[commander]
    end

    E1 -->|attitude control| F1[logger / MAVLink / QGC]
    E2 -->|position control| F1
    E3 -->|missions / point nav| F1
    E4 -->|prearm / health checks| F1
```

---

## Key Notes

- In **INS mode**, `sbgecom` publishes fused attitude, local/global positions, and estimator status.  
  The **gyro path** remains active (`sensor_gyro → VehicleAngularVelocity → vehicle_angular_velocity`) to provide body rates.

- In **Sensor mode**, SBG acts as a smart IMU/GNSS source feeding PX4’s internal **sensors** and **EKF2**.

- The **commander** relies on `estimator_status` and validity flags for arming and health checks.

- The **rate controller** always consumes `vehicle_angular_velocity`, regardless of source.

---

© 2025 — PX4 / SBG Systems Integration Notes
