#!/usr/bin/env bash
# Task 2.2 - IPC between two Ubuntu containers over a shared Unix socket.
# Follows https://medium.com/techanic/docker-containers-ipc-using-sockets-part-1
# with the corrections from the assignment brief:
#   - filename is ipc_server.py (not ipc-server.py)
#   - use --rm (two dashes)
# IPC namespace is shared via --ipc=container:<server>. The socket file itself
# lives in a host-mounted volume so both containers see the same inode.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$HERE/../.." && pwd)"
LOG_DIR="$PROJECT_ROOT/logs/task2"
mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/02_ipc_demo.log"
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
    docker rm -f a2-ipc-server a2-ipc-client >/dev/null 2>&1 || true
    docker volume rm -f a2-ipc-sock >/dev/null 2>&1 || true
}
trap cleanup EXIT

run "docker build -t a2-ipc-server $HERE/server"
run "docker build -t a2-ipc-client $HERE/client"
pause

cleanup
run "docker volume create a2-ipc-sock"

# Start the server with the shared IPC namespace + volume for the socket
run "docker run -d --name a2-ipc-server \
    --ipc=shareable \
    -v a2-ipc-sock:/tmp/ipc_sock \
    a2-ipc-server"
sleep 1
run "docker logs a2-ipc-server"
pause

# Run the client sharing the server's IPC namespace, with --rm
run "docker run --rm --name a2-ipc-client \
    --ipc=container:a2-ipc-server \
    -v a2-ipc-sock:/tmp/ipc_sock \
    -e IPC_MESSAGE='hello from the UE container' \
    a2-ipc-client"
pause

run "docker logs a2-ipc-server"

echo "Done. Log saved to $LOG"
