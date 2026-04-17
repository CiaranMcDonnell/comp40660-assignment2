#!/usr/bin/env bash
# Task 2.1 - Default bridge connectivity with three alpine containers.
# Follows https://docs.docker.com/engine/network/drivers/bridge/#usage-examples

set -euo pipefail

LOG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/logs/task2"
mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/01_bridge_demo.log"
: > "$LOG"

run() { echo "+ $*" | tee -a "$LOG"; eval "$@" 2>&1 | tee -a "$LOG"; }

cleanup() { docker rm -f a2-alpine1 a2-alpine2 a2-alpine3 >/dev/null 2>&1 || true; }
trap cleanup EXIT

cleanup

run "docker network inspect bridge --format 'default bridge: {{.Name}} ({{(index .IPAM.Config 0).Subnet}})'"

# Start three alpine containers attached to the default bridge.
# NOTE: per-container network aliases are not resolved on the *default* bridge,
# so we ping by IP (matches the Docker docs example).
run "docker run -dit --name a2-alpine1 alpine ash"
run "docker run -dit --name a2-alpine2 alpine ash"
run "docker run -dit --name a2-alpine3 alpine ash"

run "docker ps --filter name=a2-alpine"

ALPINE2_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' a2-alpine2)
ALPINE3_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' a2-alpine3)
ALPINE1_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' a2-alpine1)
echo "alpine1=$ALPINE1_IP  alpine2=$ALPINE2_IP  alpine3=$ALPINE3_IP" | tee -a "$LOG"

run "docker exec a2-alpine1 ping -c 3 $ALPINE2_IP"
run "docker exec a2-alpine1 ping -c 3 $ALPINE3_IP"
run "docker exec a2-alpine2 ping -c 3 $ALPINE3_IP"
run "docker exec a2-alpine2 ping -c 3 $ALPINE1_IP"

echo "Done. Log saved to $LOG"
