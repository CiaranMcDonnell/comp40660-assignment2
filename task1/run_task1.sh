#!/usr/bin/env bash
# Task 1 - Basic Docker Virtualization.
# Executes every step and tees output to logs/ for the design doc.
# Scoped to assignment-prefixed container/image names so it does not touch
# other containers running on this host.

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$PROJECT_ROOT/logs/task1"
mkdir -p "$LOG_DIR"

DH_USER="cmd000"
UBUNTU_IMAGE_TAG="$DH_USER/comp40660-edge-ubuntu:latest"

log() { echo -e "\n\033[1;34m[task1]\033[0m $*"; }
run() { echo "+ $*" | tee -a "$CURRENT_LOG"; eval "$@" 2>&1 | tee -a "$CURRENT_LOG"; }
pause() {
    [[ "${NO_PAUSE:-0}" == "1" ]] && return 0
    echo
    while true; do
        read -n1 -r -p $'\033[1;33m── press y to continue, q to abort ──\033[0m ' k
        echo
        case "$k" in
            y|Y) return 0 ;;
            q|Q) echo "aborted"; exit 1 ;;
        esac
    done
}

CURRENT_LOG="$LOG_DIR/01_images.log"
: > "$CURRENT_LOG"
log "Step 1: pulling and running hello-world, busybox, alpine"
run "docker run --rm --name a2-hello hello-world"
run "docker run --rm --name a2-busybox busybox echo 'hello from busybox'"
run "docker run --rm --name a2-alpine  alpine     uname -a"
pause

CURRENT_LOG="$LOG_DIR/02_list_and_cleanup.log"
: > "$CURRENT_LOG"
log "Step 2: listing all containers (including exited)"
run "docker ps -a"
# The brief says "remove all the running containers and their images"; we scope
# the actual removal to the a2-* prefix because other services are running on
# this machine. The listing above is unfiltered to match the brief.
log "Removing assignment-prefixed containers only (leaves other host containers alone)"
run "docker ps -a --filter 'name=a2-' --format '{{.ID}}' | xargs -r docker rm -f"
log "Removing the three demo images"
run "docker rmi -f hello-world busybox alpine || true"
log "Current image list"
run "docker images"
pause

CURRENT_LOG="$LOG_DIR/03_nginx.log"
: > "$CURRENT_LOG"
log "Step 3: running Nginx with custom HTML on port 8088"
run "docker rm -f a2-nginx 2>/dev/null || true"
run "docker run -d --name a2-nginx -p 8088:80 \
    -v $PROJECT_ROOT/task1/nginx:/usr/share/nginx/html:ro \
    nginx"
sleep 2
run "docker ps --filter name=a2-nginx"
run "curl -s http://localhost:8088 | head -40"
pause

CURRENT_LOG="$LOG_DIR/04_ubuntu_setup.log"
: > "$CURRENT_LOG"
log "Step 4-5: starting ubuntu container, installing nano, creating group dir"
run "docker rm -f a2-ubuntu 2>/dev/null || true"
run "docker run -dit --name a2-ubuntu ubuntu:24.04 bash"
run "docker exec a2-ubuntu apt-get update -y"
run "docker exec a2-ubuntu apt-get install -y nano iputils-ping"
run "docker exec a2-ubuntu bash -c 'mkdir -p /root/comp40660-edge'"
run "docker exec a2-ubuntu bash -c 'cat > /root/comp40660-edge/members.txt <<EOF
COMP 40660 - Edge Computing Assignment
Group members:
- Ciaran McDonnell
EOF'"
run "docker exec a2-ubuntu bash -c 'ls -la /root/comp40660-edge && cat /root/comp40660-edge/members.txt'"
run "docker exec a2-ubuntu which nano"
pause

CURRENT_LOG="$LOG_DIR/05_commit_push.log"
: > "$CURRENT_LOG"
log "Step 6: committing ubuntu container to image $UBUNTU_IMAGE_TAG"
run "docker commit -m 'COMP40660 edge assignment - Task 1' -a 'Ciaran McDonnell' a2-ubuntu $UBUNTU_IMAGE_TAG"
run "docker images | head -5"
if [[ "${PUSH:-0}" == "1" ]]; then
    log "Pushing to Docker Hub (requires 'docker login' first)"
    run "docker push $UBUNTU_IMAGE_TAG"
else
    log "Skipping docker push (set PUSH=1 after 'docker login' to enable)."
    echo "   To push:    docker login && PUSH=1 $0" | tee -a "$CURRENT_LOG"
fi

log "Task 1 complete. Logs saved to $LOG_DIR"
