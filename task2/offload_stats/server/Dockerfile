FROM ubuntu:24.04
RUN apt-get update -y \
 && apt-get install -y --no-install-recommends python3 \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY stats_server.py /app/stats_server.py
CMD ["python3", "/app/stats_server.py"]
