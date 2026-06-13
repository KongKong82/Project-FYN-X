# Camera & Face Recognition Setup Guide

## 🎯 Goal
Add camera support with face detection and recognition to FYN-X for local testing.

## 📦 Installation

### Basic (Face Detection Only)

```bash
# Install OpenCV
pip install opencv-python --break-system-packages
```

**This gives you:**
- ✅ Camera access
- ✅ Face detection (boxes around faces)
- ❌ Face recognition (identifying people)

### Advanced (Face Recognition)

```bash
# Install face_recognition library
pip install face-recognition --break-system-packages
```

**⚠️ Note for Windows users:**
- Requires Visual C++ Build Tools
- If installation fails, see troubleshooting below

**This gives you:**
- ✅ Camera access
- ✅ Face detection
- ✅ Face recognition (identify specific people)

## 🚀 Quick Start

### Test Your Camera

```bash
python src/camera.py
```

This will:
1. Connect to your webcam
2. Show a 5-second preview
3. Display face detection boxes if faces are detected

### Add Face Recognition

```python
from src.camera import Camera

# Initialize camera with recognition
camera = Camera(
    source='local',           # Use local webcam
    camera_id=0,             # Default camera
    enable_face_detection=True,
    enable_face_recognition=True
)

# Connect
camera.connect()

# Add yourself to the database
print("Look at the camera...")
camera.add_face("Riley")  # Your name

# Now test recognition
frame = camera.capture_frame()
name = camera.recognize_face(frame)
print(f"Recognized: {name}")  # Should print "Riley"

camera.disconnect()
```

## 🎭 Face Recognition Workflow

### Step 1: Add Faces to Database

```python
from src.camera import Camera

camera = Camera(source='local', enable_face_recognition=True)
camera.connect()

# Method 1: Capture from camera
camera.add_face("Riley")

# Method 2: From saved image
import cv2
frame = cv2.imread("photo.jpg")
camera.add_face("Alex", frame)

camera.disconnect()
```

Faces are saved to: `data/faces/Riley.npy`

### Step 2: Use Recognition

```python
camera = Camera(source='local', enable_face_recognition=True)
camera.connect()

# Camera automatically loads known faces
print(f"Known faces: {camera.list_known_faces()}")

# Recognize in real-time
while True:
    frame = camera.capture_frame()
    name = camera.recognize_face(frame)
    
    if name:
        print(f"Hello, {name}!")
    
    if cv2.waitKey(1) & 0xFF == ord('q'):
        break

camera.disconnect()
```

## 🔧 Integration with FYN-X

### Option 1: Face Recognition at Startup

Add to `FYNX_run.py`:

```python
from src.camera import Camera

# In FynxRunner.__init__
self.camera = None
if use_camera:
    self.camera = Camera(source='local', enable_face_recognition=True)
    if self.camera.connect():
        print("[CAMERA] Connected")

# In start_conversation
if self.camera:
    frame = self.camera.capture_frame()
    name = self.camera.recognize_face(frame)
    if name:
        self.current_speaker_name = name
        print(f"[CAMERA] Recognized: {name}")
```

### Option 2: Continuous Monitoring

```python
def monitor_camera(camera, callback):
    """Monitor camera for face changes."""
    import time
    last_name = None
    
    while True:
        frame = camera.capture_frame()
        name = camera.recognize_face(frame)
        
        if name and name != last_name:
            callback(name)  # New person detected
            last_name = name
        
        time.sleep(1)  # Check every second

# Start in background thread
import threading
thread = threading.Thread(
    target=monitor_camera, 
    args=(camera, on_person_changed),
    daemon=True
)
thread.start()
```

## 🎨 Camera Sources

### Local Webcam (Default)

```python
camera = Camera(
    source='local',
    camera_id=0  # 0 = default, 1 = external webcam, etc.
)
```

### Edge Device (Future)

```python
camera = Camera(
    source='edge',
    # Will use RTSP/HTTP stream from Raspberry Pi
)
```

**Note**: Edge camera not yet implemented. Use `source='local'` for now.

## 🐛 Troubleshooting

### "No module named 'cv2'"

```bash
pip install opencv-python --break-system-packages
```

### "face_recognition installation failed" (Windows)

**Option 1: Install Build Tools**
1. Download Visual Studio Build Tools:
   https://visualstudio.microsoft.com/downloads/#build-tools-for-visual-studio-2022
2. Install "Desktop development with C++"
3. Retry: `pip install face-recognition --break-system-packages`

**Option 2: Use pre-compiled wheel**
1. Download from: https://github.com/z-mahmud22/Dlib_Windows_Python3.x
2. Install: `pip install dlib-19.22.99-cp311-cp311-win_amd64.whl`
3. Then: `pip install face-recognition --break-system-packages`

**Option 3: Skip face recognition**
Just use face detection (no recognition):
```python
camera = Camera(enable_face_recognition=False)
```

### "Camera not found" / "Could not open camera"

**Check available cameras:**
```python
import cv2

for i in range(5):  # Test camera IDs 0-4
    cap = cv2.VideoCapture(i)
    if cap.isOpened():
        print(f"Camera {i}: ✓ Available")
        cap.release()
    else:
        print(f"Camera {i}: ✗ Not found")
```

**Common fixes:**
- Make sure webcam is connected
- Close other apps using camera (Zoom, Teams, etc.)
- Try different `camera_id` values
- Check webcam permissions (Windows Settings → Privacy → Camera)

### "Face not recognized" (even though it's in database)

**Tips for better recognition:**
- Good lighting (face camera, avoid backlighting)
- Face camera directly (not at an angle)
- Remove glasses/hats if possible
- Re-add face with multiple angles:
  ```python
  camera.add_face("Riley")  # Front view
  # Turn slightly left
  camera.add_face("Riley")  # Overwrites with better encoding
  ```

### Low frame rate / laggy preview

**Reduce resolution:**
```python
cap = cv2.VideoCapture(0)
cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
```

**Skip face recognition on every frame:**
```python
frame_count = 0
name = None

while True:
    frame = camera.capture_frame()
    
    # Only recognize every 30 frames (1 second at 30fps)
    if frame_count % 30 == 0:
        name = camera.recognize_face(frame)
    
    frame_count += 1
```

## 📊 Performance

### Face Detection (OpenCV)
- Speed: **Fast** (30-60 FPS)
- Accuracy: Good for frontal faces
- CPU usage: Low

### Face Recognition (face_recognition)
- Speed: **Slower** (5-15 FPS)
- Accuracy: Excellent
- CPU usage: High (GPU not used)

**Recommendation**: 
- Use detection for real-time preview
- Use recognition only when needed (e.g., on new face detected)

## 🎯 Example: Add Yourself to FYN-X

Complete workflow:

```bash
# 1. Install
pip install opencv-python face-recognition --break-system-packages

# 2. Test camera
python src/camera.py

# 3. Add yourself
python -c "
from src.camera import Camera
import time

camera = Camera(source='local', enable_face_recognition=True)
camera.connect()

print('Look at the camera...')
time.sleep(2)  # Give you time to look

camera.add_face('Riley')
print('Face added!')

camera.disconnect()
"

# 4. Test recognition
python -c "
from src.camera import Camera

camera = Camera(source='local', enable_face_recognition=True)
camera.connect()

print('Known faces:', camera.list_known_faces())

frame = camera.capture_frame()
name = camera.recognize_face(frame)
print(f'Recognized: {name}')

camera.disconnect()
"
```

## 🚀 Next Steps

1. **Test camera**: `python src/camera.py`
2. **Add yourself**: Use script above
3. **Integrate with FYN-X**: See integration examples
4. **Test edge device**: (When hardware arrives)

For voice integration, see [MICROPHONE_SETUP.md](MICROPHONE_SETUP.md)

## Edge RealSense Cameras via Container (Raspberry Pi 3B / Zero 2W)

The FYN-X edge setup now supports RealSense cameras (D415, L515, etc.) plugged into the Pis. Everything runs in containers for reproducibility and segmented development (edge camera/container logic lives in edge-compute/; host view/docs in main/docs/setup/).

### Prerequisites on the Pis
- The Pis are accessible via SSH (keys/config set up in the FYNX agent environment; see prior setup).
- RealSense cameras plugged in (lsusb should show 8086:xxxx).
- The updated FYN-X_Edge_Setup.sh (in the repo root) will handle Docker, build the container, and run it.

### Setup (run the updated installer on the Pi)
The script auto-detects RealSense (VID 8086) and the Pi model (applies low-memory profile for Zero 2W).

```bash
# On the Pi (or scp the script from the repo and run)
bash FYN-X_Edge_Setup.sh
```

What it does for realsense:
- Curls the Dockerfile and realsense_entrypoint.sh from the repo (https://raw.githubusercontent.com/KongKong82/Project-FYN-X/main/edge-compute/...)
- Builds the image locally as fyn-x_edge:realsense (arm64 friendly; includes realsense-ros + web_video_server).
- Writes a realsense-specific docker-compose.yml (network: host, devices: /dev/bus/usb, env ROS_DOMAIN_ID + REALSENSE_PROFILE based on model detection from the script's existing low-mem logic).
- Runs via docker compose (or the systemd service).

The container entrypoint launches:
- ros2 launch realsense2_camera rs_launch.py with the profile (e.g. 640x480@15 for Zero, higher for 3B) + depth aligned.
- ros2 run web_video_server web_video_server (port 8080, for live view).

**Note on the 3B (if it had the old generic setup running):** Re-running the script will stop the old container, (re)build with realsense support, write the new compose, and start the new one.

### Topics Published
Standard RealSense ROS topics (examples; full list via ros2 topic list):
- /camera/color/image_raw (and camera_info)
- /camera/aligned_depth_to_color/image_raw
- /camera/depth/image_rect_raw
- /camera/pointcloud (if enabled in launch)
- etc.

The realsense2_camera node provides intrinsics, timestamps, etc. for proper use in vision/memory pipelines.

### Verify Topics Are Published (ros2 commands)
**From the agent (via SSH to Pi, inside the running container):**
```bash
# For 3B
ssh -F /tmp/fynx_ssh_config pi3b 'docker ps | grep fynx ; docker exec fynx-edge-fynx_edge-1 bash -c "source /opt/ros/humble/setup.bash && ros2 topic list | grep -E \"camera|realsense|color|depth\"" '

# For Zero 2W (container name may be fynx-edge-fynx_edge-1 or from docker ps)
ssh -F /tmp/fynx_ssh_config pi0 'docker ps | grep fynx ; docker exec fynx-edge-fynx_edge-1 bash -c "source /opt/ros/humble/setup.bash && ros2 topic list | grep -E \"camera|realsense|color|depth\"" '
```

**From the main compute (host), containerized (no native ROS2 required on host):**
```bash
docker run --rm --network host -e ROS_DOMAIN_ID=0 ros:humble-ros-core \
  bash -c "source /opt/ros/humble/setup.bash && ros2 topic list | grep -E 'camera|realsense' "
```

(If multicast/discovery has issues across the LAN, the ssh + exec method always works. Set ROS_IP if needed.)

Use `ros2 topic hz /camera/color/image_raw` or `ros2 topic echo ...` (with --timeout) to confirm publishing rate/data.

### Live View of the Streams on Main Compute
The container includes web_video_server (launched alongside the realsense node).

On the main computer, open a browser to the stream viewer pages (no ROS/GUI install needed on host):

- 3B color: http://192.168.67.112:8080/stream_viewer?topic=/camera/color/image_raw
- 3B depth (aligned): http://192.168.67.112:8080/stream_viewer?topic=/camera/aligned_depth_to_color/image_raw
- Zero 2W color: http://192.168.67.111:8080/stream_viewer?topic=/camera/color/image_raw
- Zero 2W depth: http://192.168.67.111:8080/stream_viewer?topic=/camera/aligned_depth_to_color/image_raw

The server at :8080 also has a list of all streams (/ for the index).

**Alternative (if host has ROS2 or via container, for native viewers):**
```bash
# Color
ros2 run image_view image_view --ros-args -r image:=/camera/color/image_raw

# Or rqt (multi stream, better for depth)
rqt_image_view
# (remap or select the topic in the UI; for depth use depth_image_view or rviz with camera plugin)
```

For a fully containerized viewer on host (GUI with X11 forwarding, if your host display supports it):
```bash
docker run --rm --network host -e ROS_DOMAIN_ID=0 -e DISPLAY=$DISPLAY -v /tmp/.X11-unix:/tmp/.X11-unix \
  ros:humble-desktop rqt_image_view
```

### Troubleshooting / Editing the Container
- **Container not publishing or wrong topics**: Check logs `docker logs fynx-edge-fynx_edge-1` (or the name from docker ps). Realsense node may need specific profile or udev rules on the Pi (the setup handles basic USB).
- **No depth or low fps on Zero**: The script uses the model detection to set lower REALSENSE_PROFILE (e.g. 424x240 or 640x480@low fps). Edit the launch in the entrypoint or re-run setup after adjusting.
- **USB not visible in container**: The compose uses /dev/bus/usb (standard for realsense). If issues, add --privileged or specific /dev/video* (the setup script can be extended).
- **Edit the container**: Edit `edge-compute/Dockerfile` and/or `edge-compute/realsense_entrypoint.sh` in the repo. Rebuild (the script will do `docker build -t fyn-x_edge:realsense .` on the Pi when re-run) and re-apply the compose/up. This is the "edited and have things added" part — the source is now in the repo for later people.
- **Build time on Zero**: Heavy (source build of realsense-ros + colcon); build on the 3B (more RAM/CPU) then `docker save fyn-x_edge:realsense | ssh ... pi0 'docker load'` (or use a registry). The apt path was tried first but ros-humble-realsense2-* packages are not available in the noble + humble apt lists on these Pis, so the repo Dockerfile now uses the Intel librealsense repo + source build of the wrapper (ensures the standard topics always work).
- **ROS_DOMAIN_ID**: Set in the compose env (0 by default); make sure main and edge use the same.
- **Live view not showing**: Confirm web server is up (port 8080 in logs or netstat on Pi). The topic must be published first (the realsense launch). The realsense node init can take 10-30s after container start.
- **Build canceled or long RUN fails**: The docker build over the agent ssh can get context-canceled on very long RUN layers. On the Pi itself (in a terminal you control or with `screen`/`tmux` if installed, or plain `nohup ... &`), run: `cd ~/fynx-edge && docker build --no-cache -t fyn-x_edge:realsense . 2>&1 | tee /tmp/realsense-build.log`. Then `docker compose up -d`. Tail the log from another shell to watch.

The setup is now fully through containers, the container is editable in the repo (Dockerfile + entry in edge-compute/), topics are the standard realsense ones (published by the official realsense2_camera node), verifiable with ros2 (ssh+exec or host), and live streams are available on the main via the web viewer (or native ROS tools). The first build on the 3B is the main step (source of realsense-ros); after that the systemd service (installed by the setup script) or manual compose will keep the topics flowing on boot.

### Easy Start Scripts (Recommended for Daily Use)

Instead of typing the raw `docker compose` and `ros2 topic` commands every time, use the provided start scripts:

**On an Edge Pi (after the initial `FYN-X_Edge_Setup.sh`):**
```bash
cd ~/fynx-edge
./start_edge.sh                 # Start (or ensure running) + full health check
./start_edge.sh --verify-only   # Just verify topics + web server + camera
./start_edge.sh --restart       # Force a clean restart of the container
```

The script on the Pi will print the exact live view URLs for your main computer and exit non-zero if something is wrong.

**On the Main Compute Unit:**
```bash
./start_main.sh                 # Check both edges + host ROS visibility + print all viewer links
./start_main.sh --start-edges   # Also try to remotely kick the containers on the Pis
./start_main.sh --verify-only   # Pure checks (very fast)
```

These scripts live in the repo:
- `edge-compute/start_edge.sh`  (scp or copy to each Pi's `~/fynx-edge/`)
- `start_main.sh`               (run from the root of the Project-FYN-X checkout on your main machine)

They are the easiest way to get going and to confirm "all steps have been satisfied" for the camera pipeline.

See also the edge-compute/ docs for related TTS/network ROS2, and main/docs/development/ for overall segmentation and agent guidelines.

For the old generic camera path (non-realsense), the script still supports it for backward compat.

**"I shall remember the streams most faithfully, Master."** - FYN-X (now with RealSense eyes on the edge)
