"""
Offloading scenario B - UE side.

Sends a JPEG image to the edge container for MobileNetV2 classification,
reports top-3 labels + edge compute time + end-to-end round trip. This
emulates a resource-constrained 5G UE offloading heavy ML inference to
the MEC edge.
"""
import json
import os
import socket
import struct
import sys
import time

SOCK_PATH = "/tmp/ipc_sock/ml.sock"
IMAGE_PATH = os.environ.get("IMAGE_PATH", "/app/sample.jpg")


def wait_for_sock() -> None:
    for _ in range(60):
        if os.path.exists(SOCK_PATH):
            return
        time.sleep(0.5)
    print(f"[ue] socket {SOCK_PATH} never appeared", file=sys.stderr)
    sys.exit(1)


def main() -> None:
    wait_for_sock()

    with open(IMAGE_PATH, "rb") as f:
        image_bytes = f.read()

    header = json.dumps({
        "kind": "image",
        "image_len": len(image_bytes),
        "meta": {"source": os.path.basename(IMAGE_PATH)},
    }).encode("utf-8")

    print(f"[ue] offloading {len(image_bytes)} B image to edge...")

    t0 = time.perf_counter()
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.connect(SOCK_PATH)
        s.sendall(struct.pack("<I", len(header)))
        s.sendall(header)
        s.sendall(image_bytes)
        line = s.makefile("rb").readline()
    rtt_ms = (time.perf_counter() - t0) * 1000.0

    reply = json.loads(line.decode("utf-8"))
    if reply.get("op") == "error":
        print(f"[ue] edge error: {reply['detail']}", file=sys.stderr)
        sys.exit(2)

    print("[ue] classification results from edge:")
    for i, pred in enumerate(reply["top_k"], 1):
        print(f"   {i}. {pred['label']:<40} conf={pred['confidence']:.3f}")
    print(f"[ue] edge compute       = {reply['edge_compute_ms']:.3f} ms")
    print(f"[ue] end-to-end round   = {rtt_ms:.3f} ms")
    print(f"[ue] transport overhead = {rtt_ms - reply['edge_compute_ms']:.3f} ms")


if __name__ == "__main__":
    main()
