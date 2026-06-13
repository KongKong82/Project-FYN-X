#!/bin/bash
set -e

# Source ROS humble
source /opt/ros/humble/setup.bash

# Source the locally built realsense-ros (from the Dockerfile source build step) if present.
# This provides the realsense2_camera node and launch files for the standard topics.
source /opt/realsense-ros/install/setup.bash 2>/dev/null || echo "[entry] no /opt/realsense-ros install (falling back to system if any)"

# Profile from env (written by setup script into compose based on Pi model / CAM_ detection).
# 640,480,15 is safe/low-mem for both 3B and especially Zero 2W. Tune higher on 3B if wanted (e.g. 848,480,30).
PROFILE=${REALSENSE_PROFILE:-"640,480,15"}

echo "[FYN-X Edge RealSense] Launching with profile: $PROFILE"
echo "[FYN-X Edge RealSense] Standard topics will be published: /camera/color/image_raw , /camera/aligned_depth_to_color/image_raw , /camera/depth/* , camera_info etc."
echo "[FYN-X Edge RealSense] Live view (open in browser on your main computer):"
echo "  http://<pi-ip>:8080/stream_viewer?topic=/camera/color/image_raw"
echo "  http://<pi-ip>:8080/stream_viewer?topic=/camera/aligned_depth_to_color/image_raw"
echo "  (or / for index of all streams)"
echo "[FYN-X Edge RealSense] Verify from agent: ssh -F /tmp/fynx_ssh_config <pi> 'docker exec ... ros2 topic list | grep camera'"
echo "[FYN-X Edge RealSense] Or from this main host: docker run --rm --network host -e ROS_DOMAIN_ID=0 ros:humble-ros-core bash -c 'source /opt/ros/humble/setup.bash && ros2 topic list | grep camera'"

# Launch the official realsense node (this is what publishes "their rostopics").
# Color + aligned depth enabled; infra/gyro/accel off to conserve CPU/RAM on Pis.
# The node will initialize the camera (D415 or L515) using the USB device passed via compose.
ros2 launch realsense2_camera rs_launch.py \
  rgb_camera.profile:=$PROFILE \
  depth_module.profile:=$PROFILE \
  enable_color:=true \
  enable_depth:=true \
  align_depth.enable:=true \
  enable_infra1:=false \
  enable_infra2:=false \
  enable_gyro:=false \
  enable_accel:=false \
  & 

# web_video_server (mjpeg) for zero-install live view in any browser on the main compute / LAN.
# Port 8080, network_mode:host in compose makes it directly reachable at the Pi IP.
ros2 run web_video_server web_video_server --ros-args -p port:=8080

# Keep the container up (web server is the foreground process).
wait
