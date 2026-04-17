FROM ubuntu:24.04

RUN apt-get update -y \
 && apt-get install -y --no-install-recommends python3 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY ipc_client.py /app/ipc_client.py

CMD ["python3", "/app/ipc_client.py"]
