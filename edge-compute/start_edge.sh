#!/bin/bash
# =============================================================================
# FYN-X Edge Start + Verify (RealSense Camera)
# =============================================================================
# Run this on the Raspberry Pi (after FYN-X_Edge_Setup.sh has been run once).
#
# What it does:
#   - Checks prerequisites (RealSense camera, Docker, compose file, image).
#   - Starts/restarts the camera container (realsense node + web server).
#   - Verifies that standard ROS topics are publishing.
#   - Verifies the web video server is serving streams.
#   - Prints easy-to-use live view URLs for your main computer.
#
# Usage (on the Pi):
#   chmod +x start_edge.sh
#   ./start_edge.sh                 # start + full verify
#   ./start_edge.sh --verify-only   # just check everything (no start)
#   ./start_edge.sh --restart       # force container restart
#   ./start_edge.sh --build         # (re)build the image first if needed
#   ./start_edge.sh --help
#
# After the first run of the big setup script, you can also just do:
#   cd ~/fynx-edge && ./start_edge.sh   (if you copy this script there)
#
# Live views (open these in a browser on your MAIN computer):
#   http://<pi-ip>:8080/stream_viewer?topic=/camera/color/image_raw
#   http://<pi-ip>:8080/stream_viewer?topic=/camera/aligned_depth_to_color/image_raw
#
# "I shall remember the streams most faithfully, Master." - FYN-X
# =============================================================================

set -euo pipefail

# --- Config ---
COMPOSE_DIR="${COMPOSE_DIR:-$HOME/fynx-edge}"
CONTAINER_NAME_HINT="fynx_edge"
ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-0}"
KEY_TOPICS=("/camera/color/image_raw" "/camera/aligned_depth_to_color/image_raw" "/camera/color/camera_info")
WEB_PORT=8080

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
die()   { fail "$*"; exit 1; }

usage() {
  cat <<EOF
FYN-X Edge RealSense Start + Verify

Options:
  --verify-only     Only run checks, do not start anything
  --restart         Force docker compose down + up
  --build           Build the image (docker build) before starting
  --compose-dir DIR Override compose directory (default: $HOME/fynx-edge)
  --help            This help
EOF
}

# --- Arg parsing ---
VERIFY_ONLY=false
FORCE_RESTART=false
DO_BUILD=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --verify-only) VERIFY_ONLY=true; shift ;;
    --restart) FORCE_RESTART=true; shift ;;
    --build) DO_BUILD=true; shift ;;
    --compose-dir) COMPOSE_DIR="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1 (see --help)" ;;
  esac
done

# --- Helpers ---
have_cmd() { command -v "$1" >/dev/null 2>&1; }

get_container_id() {
  # Prefer compose
  if [[ -f "$COMPOSE_DIR/docker-compose.yml" ]]; then
    (cd "$COMPOSE_DIR" && docker compose ps -q 2>/dev/null | head -1) || true
  fi
  # Fallback
  if [[ -z "${CONTAINER_ID:-}" ]]; then
    docker ps -q --filter "name=${CONTAINER_NAME_HINT}" --filter "ancestor=fyn-x_edge:realsense" 2>/dev/null | head -1 || true
  fi
}

wait_for_topic() {
  local cid="$1"
  local topic="$2"
  local timeout="${3:-30}"
  local start=$(date +%s)

  while true; do
    if timeout 5 docker exec "$cid" bash -c "
      source /opt/ros/humble/setup.bash 2>/dev/null || true
      source /opt/realsense-ros/install/setup.bash 2>/dev/null || true
      ros2 topic list 2>/dev/null | grep -q \"$topic\"
    " >/dev/null 2>&1; then
      return 0
    fi
    if (( $(date +%s) - start > timeout )); then
      return 1
    fi
    sleep 2
  done
}

# --- Checks ---
check_realsense_camera() {
  if lsusb 2>/dev/null | grep -qi "8086:"; then
    ok "RealSense camera detected (VID 8086)"
    return 0
  else
    fail "No RealSense camera found (expected VID 8086)"
    return 1
  fi
}

check_docker() {
  if ! have_cmd docker; then
    fail "Docker not installed"
    return 1
  fi
  if ! docker info >/dev/null 2>&1; then
    fail "Docker daemon not running or permission denied (add user to docker group?)"
    return 1
  fi
  ok "Docker is available"
}

ensure_compose_dir() {
  if [[ ! -d "$COMPOSE_DIR" ]]; then
    die "Compose directory not found: $COMPOSE_DIR\nRun FYN-X_Edge_Setup.sh first or set COMPOSE_DIR."
  fi
  if [[ ! -f "$COMPOSE_DIR/docker-compose.yml" ]]; then
    die "docker-compose.yml not found in $COMPOSE_DIR\nRun the setup script again."
  fi
  cd "$COMPOSE_DIR"
  ok "Compose directory: $(pwd)"
}

check_image() {
  if docker images --format '{{.Repository}}:{{.Tag}}' | grep -q "fyn-x_edge:realsense"; then
    ok "Image fyn-x_edge:realsense exists"
    return 0
  else
    warn "Image fyn-x_edge:realsense not present"
    return 1
  fi
}

build_image() {
  info "Building fyn-x_edge:realsense (this can take a long time on first run)..."
  docker build --no-cache -t fyn-x_edge:realsense . 2>&1 | tail -20
  ok "Build complete (or failed above)"
}

start_or_restart() {
  if $FORCE_RESTART; then
    info "Force restarting container..."
    docker compose down || true
  fi

  info "Starting container (docker compose up -d)..."
  docker compose up -d

  # Give the entrypoint a moment to start the nodes
  sleep 3

  ok "Container requested to start"
}

verify_container_running() {
  local cid
  cid=$(get_container_id)
  if [[ -z "$cid" ]]; then
    # Try to get it after a short wait
    sleep 4
    cid=$(get_container_id)
  fi
  if [[ -z "$cid" ]]; then
    fail "No running container found for fyn-x_edge:realsense"
    docker compose ps || true
    return 1
  fi
  local status
  status=$(docker inspect --format '{{.State.Status}}' "$cid" 2>/dev/null || echo "unknown")
  if [[ "$status" == "running" ]]; then
    ok "Container running: $cid"
    echo "$cid"
    return 0
  else
    fail "Container not running (status: $status)"
    docker logs --tail 20 "$cid" 2>/dev/null || true
    return 1
  fi
}

verify_ros_topics() {
  local cid="$1"
  info "Checking for standard RealSense topics inside container (may take a few seconds while the camera initializes)..."

  local missing=0
  for topic in "${KEY_TOPICS[@]}"; do
    if wait_for_topic "$cid" "$topic" 45; then
      ok "Topic present: $topic"
    else
      fail "Topic MISSING after timeout: $topic"
      missing=1
    fi
  done

  # Quick rate check on color (best effort, short window)
  if [[ $missing -eq 0 ]]; then
    info "Sampling publish rate for /camera/color/image_raw (5s window)..."
    local rate
    rate=$(timeout 8 docker exec "$cid" bash -c '
      source /opt/ros/humble/setup.bash 2>/dev/null || true
      source /opt/realsense-ros/install/setup.bash 2>/dev/null || true
      ros2 topic hz /camera/color/image_raw --window 5 2>/dev/null | grep -o "average rate: [0-9.]*" | tail -1 || true
    ' | cat) || true

    if [[ -n "$rate" ]]; then
      ok "Publish rate: $rate"
    else
      warn "Could not get clean hz sample (normal if camera just started)"
    fi
  fi

  return $missing
}

verify_web_server() {
  local cid="$1"
  info "Checking web_video_server on port $WEB_PORT..."

  # Inside container
  if docker exec "$cid" bash -c "curl -fsS --max-time 4 http://localhost:${WEB_PORT}/ >/dev/null 2>&1"; then
    ok "Web server responding inside container (http://localhost:${WEB_PORT}/)"
  else
    warn "Web server not responding inside container yet"
  fi

  # From host (same as what main computer will use because of network_mode: host)
  local pi_ip
  pi_ip=$(hostname -I 2>/dev/null | awk '{print $1}' | head -1 || echo "127.0.0.1")

  if curl -fsS --max-time 5 "http://localhost:${WEB_PORT}/snapshot?topic=/camera/color/image_raw" -o /tmp/fynx_test_frame.jpg 2>/dev/null; then
    local size
    size=$(stat -c %s /tmp/fynx_test_frame.jpg 2>/dev/null || echo 0)
    if [[ "$size" -gt 1000 ]]; then
      ok "Web stream test passed from Pi host (got JPEG frame, ${size} bytes)"
      rm -f /tmp/fynx_test_frame.jpg || true
      return 0
    fi
  fi

  warn "Could not fetch a test frame yet (camera may still be initializing or topic not ready)"
  echo "  Try manually: curl \"http://localhost:${WEB_PORT}/snapshot?topic=/camera/color/image_raw\" -o /tmp/frame.jpg"
  return 1
}

print_live_view_urls() {
  local pi_ip
  pi_ip=$(hostname -I 2>/dev/null | awk '{print $1}' | head -1 || echo "<pi-ip>")

  echo ""
  echo -e "${BOLD}Live view URLs (open these in a browser on your MAIN computer):${NC}"
  echo -e "  Color:   ${CYAN}http://${pi_ip}:${WEB_PORT}/stream_viewer?topic=/camera/color/image_raw${NC}"
  echo -e "  Depth:   ${CYAN}http://${pi_ip}:${WEB_PORT}/stream_viewer?topic=/camera/aligned_depth_to_color/image_raw${NC}"
  echo -e "  All streams: ${CYAN}http://${pi_ip}:${WEB_PORT}/${NC}"
  echo ""
  echo "Tip: You can also use rqt_image_view or rviz on the main computer with ROS_DOMAIN_ID=0."
}

# --- Main flow ---
main() {
  echo -e "${BOLD}=== FYN-X Edge RealSense Start + Verify ===${NC}"
  echo "Compose dir: $COMPOSE_DIR"
  echo ""

  local overall_ok=true

  check_realsense_camera || overall_ok=false
  check_docker || overall_ok=false
  ensure_compose_dir

  if $DO_BUILD || ! check_image; then
    if $DO_BUILD || [[ ! -f Dockerfile ]]; then
      info "Image missing or --build requested."
      build_image || overall_ok=false
    fi
  fi

  if $VERIFY_ONLY; then
    info "Verify-only mode: skipping start/restart"
  else
    start_or_restart
  fi

  local cid
  if cid=$(verify_container_running); then
    :
  else
    overall_ok=false
    cid=""
  fi

  if [[ -n "$cid" ]]; then
    verify_ros_topics "$cid" || overall_ok=false
    verify_web_server "$cid" || overall_ok=false
  fi

  echo ""
  if $overall_ok; then
    echo -e "${GREEN}${BOLD}=== ALL CHECKS PASSED ===${NC}"
  else
    echo -e "${RED}${BOLD}=== SOME CHECKS FAILED ===${NC}"
    echo "See messages above. Common fixes:"
    echo "  - Re-run with --build (first time source builds are slow)"
    echo "  - Check camera is firmly plugged: lsusb | grep 8086"
    echo "  - docker compose logs -f"
  fi

  print_live_view_urls

  echo "To watch container logs: docker compose logs -f"
  echo "To stop:                 docker compose down"
  echo ""

  if $overall_ok; then
    exit 0
  else
    exit 1
  fi
}

main "$@"
