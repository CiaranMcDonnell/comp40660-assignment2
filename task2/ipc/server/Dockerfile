FROM ubuntu:24.04

RUN apt-get update -y \
 && apt-get install -y --no-install-recommends python3 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY ipc_server.py /app/ipc_server.py

# IMPORTANT: filename is ipc_server.py (blog had a typo: ipc-server.py).
CMD ["python3", "/app/ipc_server.py"]
