"""
Offloading scenario A (edge-side).

Receives a batch of >=50 numeric parameters over a Unix domain socket,
computes mean / median / population standard deviation, and replies
with the result. Acts as the MEC edge "compute" node.

Protocol (newline-delimited JSON):
  request:  {"op": "stats", "values": [<float>, ...]}
  response: {"op": "stats_result", "n": <int>,
             "mean": <float>, "median": <float>, "stdev": <float>,
             "elapsed_ms": <float>}
"""
import json
import os
import socket
import statistics
import sys
import time

SOCK_DIR = "/tmp/ipc_sock"
SOCK_PATH = os.path.join(SOCK_DIR, "stats.sock")


def handle(conn: socket.socket) -> None:
    line = conn.makefile("rb").readline()
    if not line:
        return
    req = json.loads(line.decode("utf-8"))
    values = [float(v) for v in req["values"]]
    print(f"[edge] received op={req.get('op')} n={len(values)}", flush=True)

    t0 = time.perf_counter()
    result = {
        "op": "stats_result",
        "n": len(values),
        "mean": statistics.fmean(values),
        "median": statistics.median(values),
        "stdev": statistics.pstdev(values),
    }
    result["elapsed_ms"] = (time.perf_counter() - t0) * 1000.0
    print(f"[edge] computed {result}", flush=True)
    conn.sendall((json.dumps(result) + "\n").encode("utf-8"))


def main() -> None:
    os.makedirs(SOCK_DIR, exist_ok=True)
    if os.path.exists(SOCK_PATH):
        os.unlink(SOCK_PATH)
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(SOCK_PATH)
    srv.listen(4)
    print(f"[edge] listening on {SOCK_PATH}", flush=True)
    while True:
        conn, _ = srv.accept()
        with conn:
            handle(conn)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
