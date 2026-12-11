---
name: garudanav-architecture-diagram
description: Where the GarudaNav data/control-flow Excalidraw diagrams live and the non-obvious gaps found while mapping the repos (Dec 2026)
metadata:
  node_type: memory
  type: project
  originSessionId: f51347c7-afc6-4bab-8843-6849614747de
  modified: 2026-12-11T16:17:57.481Z
---

On 2026-12-11 I mapped all repos in `/home/fci/Github/phoqtek_ws/src` and drew data-flow + control-flow diagrams:
`/home/fci/Github/Documentation/doc/garudanav_data_control_flow.excalidraw.md` (Obsidian vault note) and the plain `.excalidraw` twin beside it. User's vault is `/home/fci/Github/Documentation` (Obsidian with Excalidraw plugin); their own sketch `data_flow.excalidraw.md` is separate — don't overwrite.

Non-obvious facts (verify before relying on them):
- Production VIO path: camera `/cam0/image_ros` → orbslam3 → `vio_fake_gps` → `/mavros/gps_input/gps_input` → FCU (ArduCopter, serial /dev/pixracer 921600). The ODOMETRY path (`vio_bridge`) and `map_match_gps` are launch-only.
- All flight commands go GUI → gRPC (mTLS :50051, SSH tunnel) → `ros_grpc_bridge` → MAVROS; `garudanav_guidance` PatternSession runs inside the bridge process.
- Referenced but NOT in src/: `garudanav_bringup`, `garudanav_vio_safety`, a `/map/fix` producer.

**Why:** User is onboarding ([[user-role-drone-onboarding]]) and will likely ask follow-ups or for diagram updates.
**How to apply:** Re-run mapping if repos changed; update the existing diagram rather than creating a new one.

How the drone works, in short:
- Position estimate: the cameras feed garudanav_camera, which publishes images on /cam0/image_ros at 30 Hz. garudanav_orbslam3 turns those images plus the flight controller's IMU data into a position estimate (visual-inertial odometry, VIO). It uses FastTrack, a GPU-accelerated SLAM library linked at build time. Then vio_fake_gps (in vio_mavros_bridge) converts the position into a fake GPS fix and sends it through mavros to the ArduCopter flight controller. So the drone navigates on camera-based "GPS".
- Ground station: garudanav_gui talks only to ros_grpc_bridge on the drone (gRPC with client certificates on port 50051, through an SSH tunnel). The bridge turns operator commands into mavros calls: arm, takeoff, land, flight modes, missions, parameters. Live video goes straight from the camera to the GUI over WebRTC, not through the bridge.
- Guidance: garudanav_guidance runs inside ros_grpc_bridge as a library, not as its own program. It flies pattern routes by streaming position targets to mavros.
- Not part of flight: garudanav_system only records every topic to disk. sat_course_correction is an experimental satellite-image position correction and isn't started by any service. sensor_analysis and garudanav_drone_sitl_hil are offline analysis and simulation/hardware-in-the-loop test tools.
- Control diagram extras: it also shows the safety fallbacks (bad VIO → GPS "no fix" → the flight controller lands, plus the optional ALT_HOLD switch) and the order the services start at boot.

Things to ask your team about (also listed in the diagram's notes box):
- Three things the code depends on aren't in src/: garudanav_bringup, garudanav_vio_safety, and whatever publishes /map/fix. These are red dashed boxes in the diagram.
- mavros limits the fake-GPS input to 5 Hz by default, but vio_fake_gps sends 10 Hz. The setting that might raise the limit would be in garudanav_bringup, so I couldn't check it.
- The GUI's copy of state.proto is missing a field the bridge's copy has, so their message definitions are out of sync.
- start_bridge.sh uses ROS domain 15, while every systemd service uses 21. A bridge started by hand can't see the rest of the stack.