COMP 40660 - Advances in Wireless Networking
Assignment 2: Edge Computing (Spring 2026)
School of Computer Science, University College Dublin

Group members
-------------
- Ciaran McDonnell (Student No. 21320201, individual submission)


Docker Hub images
-----------------
All images pushed under https://hub.docker.com/u/cmd000

Task 1 - committed Ubuntu container:
    cmd000/comp40660-edge-ubuntu:latest
    https://hub.docker.com/r/cmd000/comp40660-edge-ubuntu

Task 2.2 - baseline IPC hello exchange:
    cmd000/a2-ipc-server:latest
        https://hub.docker.com/r/cmd000/a2-ipc-server
    cmd000/a2-ipc-client:latest
        https://hub.docker.com/r/cmd000/a2-ipc-client

Task 2.3 - Scenario A (statistics offload):
    cmd000/a2-stats-server:latest
        https://hub.docker.com/r/cmd000/a2-stats-server
    cmd000/a2-stats-client:latest
        https://hub.docker.com/r/cmd000/a2-stats-client

Task 2.4 - Scenario B (MobileNetV2 image classification offload):
    cmd000/a2-ml-server:latest
        https://hub.docker.com/r/cmd000/a2-ml-server
    cmd000/a2-ml-client:latest
        https://hub.docker.com/r/cmd000/a2-ml-client


GitHub repository
-----------------
Full source (scripts, Dockerfiles, Python, design-doc Typst source, run logs):
    https://github.com/CiaranMcDonnell/comp40660-edge-assignment


Task 1 image contents
---------------------
    - Ubuntu 24.04 (Noble) base
    - nano + iputils-ping installed via apt
    - /root/comp40660-edge/members.txt with the group member list

To pull and verify:
    docker pull cmd000/comp40660-edge-ubuntu:latest
    docker run --rm -it cmd000/comp40660-edge-ubuntu:latest bash
    # inside the container:
    cat /root/comp40660-edge/members.txt
    which nano
    ping -c 3 8.8.8.8


Repository layout
-----------------
    task1/                       Task 1 - basic Docker virtualization
        nginx/index.html             Custom page served by Nginx
        run_task1.sh                 End-to-end runner for Task 1
    task2/
        bridge/                  Task 2.1 default-bridge ping demo
        ipc/                     Task 2.2 IPC socket demo (server + client)
        offload_stats/           Task 2.3 Scenario A - statistics offload
        offload_ml/              Task 2.4 Scenario B - MobileNetV2 inference
    design-doc/
        design.typ                   Design document (Typst source)
        design.pdf                   Compiled 6-page PDF (Brightspace submission)
    scripts/push_all_images.sh   Helper - tag + push every Task 2 image
    logs/                        Captured terminal output from each demo run


How to reproduce
----------------
Requirements: Docker Engine >= 24, curl, ~1 GB free disk, internet access.

    git clone https://github.com/CiaranMcDonnell/comp40660-edge-assignment.git
    cd comp40660-edge-assignment

    # Task 1 (pulls hello-world/busybox/alpine/nginx/ubuntu,
    #          builds and pushes the committed Ubuntu image).
    docker login
    PUSH=1 ./task1/run_task1.sh

    # Task 2.1 - default bridge ping between 3 alpine containers
    ./task2/bridge/run_bridge_demo.sh

    # Task 2.2 - basic IPC channel between two Ubuntu containers
    ./task2/ipc/run_ipc_demo.sh

    # Task 2.3 - 60 parametric values offloaded, stats computed at edge
    ./task2/offload_stats/run_stats_demo.sh

    # Task 2.4 - image classification offload (MobileNetV2 on edge)
    ./task2/offload_ml/run_ml_demo.sh

Every runner writes its terminal output to logs/ for cross-reference with
the design document.


Brightspace submission
----------------------
Three files uploaded separately:
    design-doc/design.pdf    6-page design document
    video.mp4                ≤ 6 min walkthrough (Task 1 + Task 2 demos)
    README.txt               This file (contains Docker Hub + GitHub links)
