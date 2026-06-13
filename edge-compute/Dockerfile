# FYN-X Edge RealSense Camera Publisher (containerized, editable in repo)
# Layers on the pre-existing fyn-x_edge image (user setup) + builds realsense-ros from source
# because the ros-humble-realsense2-* apt packages are not available in all bases (e.g. noble + humble).
# This ensures standard /camera/* ROS topics are published regardless of apt availability.
#
# Build (on the Pi or more powerful arm64):
#   docker build -t fyn-x_edge:realsense .
#
# The setup script detects RealSense (lsusb 8086), writes compose with /dev/bus/usb + REALSENSE_PROFILE, builds, ups.
# Entry launches rs_launch.py (standard realsense topics) + web_video_server on 8080 for live browser view on main.
#
# Live view (from any browser on the LAN/main compute):
#   http://192.168.67.112:8080/stream_viewer?topic=/camera/color/image_raw
#   http://192.168.67.112:8080/stream_viewer?topic=/camera/aligned_depth_to_color/image_raw
#   (same for .111 on the Zero)
#
# Verify topics: ros2 topic list | grep camera   (from host docker or ssh+docker exec on Pi)
FROM kongkong82/fyn-x_edge:latest

ENV DEBIAN_FRONTEND=noninteractive

# Install build tools + librealsense (Intel repo for arm64 dev headers/libs so colcon can build the ROS wrapper)
# Then build the realsense-ros packages from source (ros2-development branch is commonly used for humble-era).
RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    git \
    curl \
    ca-certificates \
    libusb-1.0-0-dev \
    libudev-dev \
    pkg-config \
    python3-colcon-common-extensions \
    python3-pip \
    && curl -sSf https://librealsense.intel.com/Debian/apt-key-gpg | apt-key add - || true \
    && echo "deb https://librealsense.intel.com/Debian/apt-repo $(lsb_release -cs 2>/dev/null || echo noble) main" > /etc/apt/sources.list.d/librealsense.list || true \
    && apt-get update \
    && apt-get install -y librealsense2-dev librealsense2-dkms || apt-get install -y librealsense2-dev || true \
    && rm -rf /var/lib/apt/lists/*

# Build realsense-ros from source (only the camera/description pkgs needed for topics + pointcloud etc).
# Shallow clone to save time/bandwidth. Use Release build. May take 10-20min on 3B first time.
RUN git clone --depth 1 https://github.com/IntelRealSense/realsense-ros.git -b ros2-development /opt/realsense-ros || \
    git clone --depth 1 https://github.com/IntelRealSense/realsense-ros.git /opt/realsense-ros \
    && cd /opt/realsense-ros \
    && source /opt/ros/humble/setup.bash \
    && colcon build --symlink-install --packages-select realsense2_camera realsense2_description \
       --cmake-args -DCMAKE_BUILD_TYPE=Release \
    && echo "source /opt/realsense-ros/install/setup.bash" >> /opt/ros/humble/setup.bash || true \
    && rm -rf /opt/realsense-ros/build /opt/realsense-ros/log || true

# The entrypoint (copied from repo) launches the standard realsense node for "their rostopics" + web server.
COPY realsense_entrypoint.sh /realsense_entrypoint.sh
RUN chmod +x /realsense_entrypoint.sh
ENTRYPOINT ["/realsense_entrypoint.sh"]
