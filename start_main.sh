#!/bin/bash
# =============================================================================
# FYN-X Main Compute Start + Edge Verification (RealSense Cameras)
# =============================================================================
# Run this on your MAIN computer (the one running the full FYN-X system).
#
# It helps you:
#   - Quickly verify that both edge devices (Pis) are reachable.
#   - Verify that the RealSense cameras are publishing standard ROS topics.
#   - See live camera streams in your browser with one click (or printed URLs).
#   - Run a cross-network topic visibility test using a throwaway ROS container.
#
# Prerequisites on this machine:
#   - Docker (for the host-side ros2 topic test)
#   - The /tmp/fynx_ssh_config + keys (set up by the agent environment)
#     OR normal ssh access to the Pis as user "kong".
#
# Usage:
#   ./start_main.sh                  # full check + print viewer links
#   ./start_main.sh --verify-only    # checks only (no remote start attempts)
#   ./start_main.sh --start-edges    # try to start containers on both edges first
#   ./start_main.sh --help
#
# The script is safe to re-run anytime.
#
# Live views (copy-paste into your browser):
#   3B (pi3b):   http://192.168.67.112:8080/stream_viewer?topic=/camera/color/image_raw
#   Zero (pi0):  http://192.168.67.111:8080/stream_viewer?topic=/camera/color/image_raw
#
# "Eyes on the edge, brain in the main compute." - FYN-X
# =============================================================================

set -euo pipefail

# --- Config (edit if your network changes) ---
EDGE_HOSTS=("pi3b:192.168.67.112" "pi0:192.168.67.111")
SSH_CONFIG="${SSH_CONFIG:-/tmp/fynx_ssh_config}"
ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-0}"
WEB_PORT=8080

# Key topics we expect from the realsense2_camera node
KEY_TOPICS=(
  "/camera/color/image_raw"
  "/camera/aligned_depth_to_color/image_raw"
  "/camera/color/camera_info"
)

# --- Colors ---
if [ -t 1 ]; then
  GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'
  CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'
else
  GREEN=''; RED=''; YELLOW=''; CYAN=''; BOLD=''; NC=''
fi

info()  { echo -e "${CYAN}[INFO]${NC}  $*"; }
ok()    { echo -e "${GREEN}✓${NC} $*"; }
warn()  { echo -e "${YELLOW}⚠${NC} $*"; }
fail()  { echo -e "${RED}✗${NC} $*" >&2; }

usage() {
  cat <<EOF
FYN-X Main Compute - Edge Camera Verification

Options:
  --verify-only     Do not attempt to start anything on the edges
  --start-edges     Try to remotely start the camera containers first
  --ssh-config FILE Use a specific ssh config (default: /tmp/fynx_ssh_config)
  --help            This help
EOF
}

# --- Arg parsing ---
VERIFY_ONLY=false
START_EDGES=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verify-only) VERIFY_ONLY=true; shift ;;
    --start-edges) START_EDGES=true; shift ;;
    --ssh-config) SSH_CONFIG="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 1 ;;
  esac
done

have_cmd() { command -v "$1" >/dev/null 2>&1; }

ssh_to_edge() {
  local host_alias="$1"
  shift
  if [[ -f "$SSH_CONFIG" ]]; then
    ssh -F "$SSH_CONFIG" "$host_alias" "$@"
  else
    # Fallback: try direct (user will be prompted or key must be in ~/.ssh)
    local ip
    ip=$(echo "$host_alias" | cut -d: -f2)
    ssh "kong@${ip}" "$@"
  fi
}

check_ssh() {
  local label="$1"
  local alias="$2"
  if ssh_to_edge "$alias" 'echo "SSH OK"' >/dev/null 2>&1; then
    ok "SSH to $label reachable"
    return 0
  else
    fail "Cannot SSH to $label (using config $SSH_CONFIG)"
    return 1
  fi
}

remote_edge_status() {
  local label="$1"
  local alias="$2"

  echo ""
  echo -e "${BOLD}=== Edge: $label ($alias) ===${NC}"

  # Try to run the edge start/verify script if it exists on the Pi
  # The edge script is usually at ~/fynx-edge/start_edge.sh after setup
  local edge_script="~/fynx-edge/start_edge.sh"

  if $START_EDGES && ! $VERIFY_ONLY; then
    info "Asking $label to start/verify its camera container..."
    # We run it with --verify-only at the end so we get a clean report
    ssh_to_edge "$alias" "
      if [[ -x $edge_script ]]; then
        $edge_script --verify-only || true
      else
        echo 'start_edge.sh not found on remote (run FYN-X_Edge_Setup.sh or scp it)'
        cd ~/fynx-edge 2>/dev/null || true
        docker compose ps 2>/dev/null || true
      fi
    " 2>&1 | cat || true
  fi

  # Always do a lightweight remote verification
  info "Quick remote verification on $label..."

  # 1. Camera present?
  if ssh_to_edge "$alias" 'lsusb 2>/dev/null | grep -qi 8086:' >/dev/null 2>&1; then
    ok "  RealSense camera present on $label"
  else
    fail "  No RealSense (8086) camera reported by $label"
  fi

  # 2. Container running?
  local cid
  cid=$(ssh_to_edge "$alias" '
    cd ~/fynx-edge 2>/dev/null || true
    docker compose ps -q 2>/dev/null | head -1 || \
    docker ps -q --filter "ancestor=fyn-x_edge:realsense" 2>/dev/null | head -1
  ' | tr -d '\r')

  if [[ -n "$cid" ]]; then
    ok "  Container running on $label (cid: ${cid:0:12})"
  else
    fail "  No realsense container running on $label"
    return 1
  fi

  # 3. Topics inside the container (via docker exec on the Pi)
  local topic_check
  topic_check=$(ssh_to_edge "$alias" "
    cd ~/fynx-edge 2>/dev/null || true
    CID=\$(docker compose ps -q 2>/dev/null | head -1 || docker ps -q --filter ancestor=fyn-x_edge:realsense | head -1)
    if [[ -n \"\$CID\" ]]; then
      docker exec \"\$CID\" bash -c '
        source /opt/ros/humble/setup.bash 2>/dev/null || true
        source /opt/realsense-ros/install/setup.bash 2>/dev/null || true
        ros2 topic list 2>/dev/null | grep -E \"camera|color|depth\" | head -8
      ' 2>/dev/null || echo 'exec failed'
    else
      echo 'no-container'
    fi
  " 2>/dev/null | cat)

  if echo "$topic_check" | grep -q "/camera/"; then
    ok "  Topics visible on $label:"
    echo "$topic_check" | sed 's/^/    /'
  else
    warn "  Topics not (yet) visible on $label"
    echo "    (output was: ${topic_check:0:120}...)"
  fi

  # 4. Web server reachable from here? (direct because network_mode:host)
  local ip
  ip=$(echo "$alias" | cut -d: -f2)
  if curl -fsS --max-time 4 "http://${ip}:${WEB_PORT}/" >/dev/null 2>&1; then
    ok "  Web server reachable at http://${ip}:${WEB_PORT}/"
  else
    warn "  Web server at http://${ip}:${WEB_PORT}/ not responding yet"
  fi
}

check_host_ros_topics() {
  echo ""
  echo -e "${BOLD}=== Host-side ROS topic visibility test ===${NC}"

  if ! have_cmd docker; then
    warn "Docker not found on this machine — skipping host ROS test."
    echo "  You can still run the command manually when Docker is available:"
    echo "  docker run --rm --network host -e ROS_DOMAIN_ID=$ROS_DOMAIN_ID ros:humble-ros-core \\"
    echo "    bash -c 'source /opt/ros/humble/setup.bash && ros2 topic list | grep -E \"camera|realsense\"'"
    return 0
  fi

  info "Running temporary ROS container with --network host (ROS_DOMAIN_ID=$ROS_DOMAIN_ID)..."
  local topics
  topics=$(docker run --rm --network host -e ROS_DOMAIN_ID=$ROS_DOMAIN_ID \
    ros:humble-ros-core \
    bash -c "
      source /opt/ros/humble/setup.bash 2>/dev/null || true
      ros2 topic list 2>/dev/null | grep -E 'camera|realsense|color|depth' | head -10 || true
    " 2>/dev/null | cat) || true

  if [[ -n "$topics" ]]; then
    ok "Topics visible from this main computer:"
    echo "$topics" | sed 's/^/  /'
    return 0
  else
    warn "No camera topics visible from host yet (normal while edges are still starting)."
    echo "  The edges publish via DDS multicast. The ssh-to-Pi method (above) is more reliable."
    return 1
  fi
}

print_viewer_links() {
  echo ""
  echo -e "${BOLD}=== Live Camera Streams (open in browser on this main computer) ===${NC}"
  echo ""
  echo -e "3B (192.168.67.112):"
  echo -e "  Color: ${CYAN}http://192.168.67.112:${WEB_PORT}/stream_viewer?topic=/camera/color/image_raw${NC}"
  echo -e "  Depth: ${CYAN}http://192.168.67.112:${WEB_PORT}/stream_viewer?topic=/camera/aligned_depth_to_color/image_raw${NC}"
  echo ""
  echo -e "Zero 2W (192.168.67.111):"
  echo -e "  Color: ${CYAN}http://192.168.67.111:${WEB_PORT}/stream_viewer?topic=/camera/color/image_raw${NC}"
  echo -e "  Depth: ${CYAN}http://192.168.67.111:${WEB_PORT}/stream_viewer?topic=/camera/aligned_depth_to_color/image_raw${NC}"
  echo ""
  echo "All streams index: append just the IP:port (e.g. http://192.168.67.112:8080/)"
  echo ""
}

main() {
  echo -e "${BOLD}=== FYN-X Main Compute — Edge Camera Verification ===${NC}"
  echo "SSH config: $SSH_CONFIG"
  echo ""

  local all_ok=true

  # 1. Basic reachability
  for entry in "${EDGE_HOSTS[@]}"; do
    local label ip
    label=$(echo "$entry" | cut -d: -f1)
    ip=$(echo "$entry" | cut -d: -f2)

    if check_ssh "$label" "$label"; then
      :
    else
      all_ok=false
      # Still try the IP form as a last attempt in status
    fi
  done

  # 2. Per-edge detailed status + optional start
  for entry in "${EDGE_HOSTS[@]}"; do
    local label alias
    label=$(echo "$entry" | cut -d: -f1)
    alias="$label"

    if ! remote_edge_status "$label" "$alias"; then
      all_ok=false
    fi
  done

  # 3. Host-side visibility test
  check_host_ros_topics || all_ok=false

  # 4. Always show the convenient links
  print_viewer_links

  # Final verdict
  echo ""
  if $all_ok; then
    echo -e "${GREEN}${BOLD}=== Edge cameras look healthy from the main compute ===${NC}"
  else
    echo -e "${YELLOW}${BOLD}=== Some edges are not fully ready yet (builds can be slow) ===${NC}"
    echo "Common next steps:"
    echo "  - On the Pi: cd ~/fynx-edge && tail -f /tmp/realsense-build.log"
    echo "  - Or run:   ./start_main.sh --start-edges   (after you fix obvious issues)"
    echo "  - Full instructions: see main/docs/setup/CAMERA_SETUP.md"
  fi
  echo ""
  echo "Re-run this script anytime to re-check."
}

main "$@"
