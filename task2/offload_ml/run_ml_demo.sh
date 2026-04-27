#!/usr/bin/env bash
# Task 2.4 - Offloading scenario B: UE sends an image, edge runs MobileNetV2.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$HERE/../.." && pwd)"
LOG_DIR="$PROJECT_ROOT/logs/task2"
mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/04_ml_offload.log"
: > "$LOG"

run() { echo "+ $*" | tee -a "$LOG"; eval "$@" 2>&1 | tee -a "$LOG"; }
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

cleanup() {
    docker rm -f a2-ml-server a2-ml-client >/dev/null 2>&1 || true
    docker volume rm -f a2-ml-sock >/dev/null 2>&1 || true
}
trap cleanup EXIT

# Ensure there's a sample image in the client build context. The Grace Hopper
# photo ships with TensorFlow examples and is the canonical ImageNet test
# image - MobileNetV2 should classify it as "military uniform".
if [[ ! -s "$HERE/client/sample.jpg" ]]; then
    run "curl -fsSL -o $HERE/client/sample.jpg \
        https://raw.githubusercontent.com/tensorflow/tensorflow/master/tensorflow/examples/label_image/data/grace_hopper.jpg"
fi

run "docker build -t a2-ml-server $HERE/server"
run "docker build -t a2-ml-client $HERE/client"
pause

cleanup
run "docker volume create a2-ml-sock"

run "docker run -d --name a2-ml-server \
    --ipc=shareable \
    -v a2-ml-sock:/tmp/ipc_sock \
    a2-ml-server"

# Wait for the edge server to bind its socket, fast-failing if it crashes.
for i in {1..60}; do
    logs=$(docker logs a2-ml-server 2>&1)
    if grep -q 'listening on' <<<"$logs"; then
        break
    fi
    if grep -qE 'Traceback|Error' <<<"$logs"; then
        echo "edge server crashed during startup:" | tee -a "$LOG"
        echo "$logs" | tee -a "$LOG"
        exit 1
    fi
    sleep 0.5
done
run "docker logs a2-ml-server"
pause

run "docker run --rm --name a2-ml-client \
    --ipc=container:a2-ml-server \
    -v a2-ml-sock:/tmp/ipc_sock \
    a2-ml-client"
pause

run "docker logs a2-ml-server"

echo "Done. Log saved to $LOG"
