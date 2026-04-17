"""
Offloading scenario A (UE-side).

Generates 60 pseudo-random sensor readings, offloads them to the edge
container for stats computation, and prints the returned mean / median /
stdev along with the end-to-end round-trip time.
"""
import json
import os
import random
import socket
import sys
import time

SOCK_PATH = "/tmp/ipc_sock/stats.sock"
N_SAMPLES = int(os.environ.get("N_SAMPLES", "60"))


def wait_for_sock() -> None:
    for _ in range(40):
        if os.path.exists(SOCK_PATH):
            return
        time.sleep(0.25)
    print(f"[ue] socket {SOCK_PATH} never appeared", file=sys.stderr)
    sys.exit(1)


def main() -> None:
    wait_for_sock()

    random.seed(42)
    values = [round(random.gauss(mu=50.0, sigma=12.0), 3) for _ in range(N_SAMPLES)]
    print(f"[ue] generated {len(values)} samples")
    print(f"[ue] first 10 = {values[:10]}")

    request = {"op": "stats", "values": values}

    t0 = time.perf_counter()
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.connect(SOCK_PATH)
        s.sendall((json.dumps(request) + "\n").encode("utf-8"))
        line = s.makefile("rb").readline()
    rtt_ms = (time.perf_counter() - t0) * 1000.0

    reply = json.loads(line.decode("utf-8"))
    print("[ue] edge reply:")
    print(f"     n        = {reply['n']}")
    print(f"     mean     = {reply['mean']:.4f}")
    print(f"     median   = {reply['median']:.4f}")
    print(f"     stdev    = {reply['stdev']:.4f}")
    print(f"     edge compute time  = {reply['elapsed_ms']:.3f} ms")
    print(f"[ue] end-to-end round trip = {rtt_ms:.3f} ms")


if __name__ == "__main__":
    main()
