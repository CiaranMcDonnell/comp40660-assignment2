#!/usr/bin/env bash
# Tag every locally-built a2-* image as cmd000/a2-*, then push to Docker Hub.
# Requires `docker login` to have been run first.
set -euo pipefail

DH_USER="cmd000"
IMAGES=(
    a2-ipc-server
    a2-ipc-client
    a2-stats-server
    a2-stats-client
    a2-ml-server
    a2-ml-client
)

for img in "${IMAGES[@]}"; do
    echo ">>> tagging and pushing $img"
    docker tag "$img:latest" "$DH_USER/$img:latest"
    docker push "$DH_USER/$img:latest"
done

echo
echo "All images pushed. Public URLs:"
for img in "${IMAGES[@]}"; do
    echo "  https://hub.docker.com/r/$DH_USER/$img"
done
