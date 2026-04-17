FROM ubuntu:24.04
RUN apt-get update -y \
 && apt-get install -y --no-install-recommends python3 \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY stats_client.py /app/stats_client.py
CMD ["python3", "/app/stats_client.py"]
