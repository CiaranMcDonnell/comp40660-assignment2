#!/usr/bin/env bash
# Task 2.3 - Offloading scenario A: 60 sensor readings -> edge -> stats back.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$HERE/../.." && pwd)"
LOG_DIR="$PROJECT_ROOT/logs/task2"
mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/03_stats_offload.log"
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
    docker rm -f a2-stats-server a2-stats-client >/dev/null 2>&1 || true
    docker volume rm -f a2-stats-sock >/dev/null 2>&1 || true
}
trap cleanup EXIT

run "docker build -t a2-stats-server $HERE/server"
run "docker build -t a2-stats-client $HERE/client"
pause

cleanup
run "docker volume create a2-stats-sock"

run "docker run -d --name a2-stats-server \
    --ipc=shareable \
    -v a2-stats-sock:/tmp/ipc_sock \
    a2-stats-server"
sleep 1
pause

run "docker run --rm --name a2-stats-client \
    --ipc=container:a2-stats-server \
    -v a2-stats-sock:/tmp/ipc_sock \
    -e N_SAMPLES=60 \
    a2-stats-client"
pause

run "docker logs a2-stats-server"

echo "Done. Log saved to $LOG"
