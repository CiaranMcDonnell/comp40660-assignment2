"""
Offloading scenario B - edge side.

Receives a JPEG/PNG image (length-prefixed) from the UE container over a
Unix domain socket, runs MobileNetV2 (quantised TFLite) inference, and
returns the top-3 ImageNet labels with confidence + edge compute time.

Wire format (little-endian, all in one TCP stream over AF_UNIX):
  u32 payload_len        # length of the JSON header in bytes
  json_header bytes      # {"kind": "image", "image_len": <int>, "meta": {...}}
  image bytes            # raw image_len bytes of the encoded image

Reply is a single newline-terminated JSON object.
"""
import io
import json
import os
import socket
import struct
import sys
import time

import numpy as np
from PIL import Image
from tflite_runtime.interpreter import Interpreter

SOCK_PATH = "/tmp/ipc_sock/ml.sock"
MODEL_PATH = "/app/model.tflite"
LABELS_PATH = "/app/labels.txt"


def load_labels() -> list[str]:
    with open(LABELS_PATH) as f:
        return [line.strip() for line in f if line.strip()]


def recv_exact(conn: socket.socket, n: int) -> bytes:
    buf = b""
    while len(buf) < n:
        chunk = conn.recv(min(65536, n - len(buf)))
        if not chunk:
            raise ConnectionError("peer closed")
        buf += chunk
    return buf


def preprocess(image_bytes: bytes) -> np.ndarray:
    img = Image.open(io.BytesIO(image_bytes)).convert("RGB").resize((224, 224))
    # Quantised model expects uint8 input in [0, 255].
    arr = np.asarray(img, dtype=np.uint8)
    return np.expand_dims(arr, axis=0)


def top_k(probs: np.ndarray, labels: list[str], k: int = 3) -> list[dict]:
    idx = np.argsort(probs)[-k:][::-1]
    return [
        {"label": labels[i], "confidence": float(probs[i]) / 255.0}
        for i in idx
    ]


def main() -> None:
    os.makedirs(os.path.dirname(SOCK_PATH), exist_ok=True)
    if os.path.exists(SOCK_PATH):
        os.unlink(SOCK_PATH)

    print("[edge-ml] loading model...", flush=True)
    interpreter = Interpreter(model_path=MODEL_PATH)
    interpreter.allocate_tensors()
    in_detail = interpreter.get_input_details()[0]
    out_detail = interpreter.get_output_details()[0]
    labels = load_labels()
    # MobileNet TFLite ships with 1001 labels (index 0 = "background").
    print(f"[edge-ml] model ready, {len(labels)} labels", flush=True)

    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(SOCK_PATH)
    srv.listen(4)
    print(f"[edge-ml] listening on {SOCK_PATH}", flush=True)

    while True:
        conn, _ = srv.accept()
        with conn:
            try:
                (hdr_len,) = struct.unpack("<I", recv_exact(conn, 4))
                header = json.loads(recv_exact(conn, hdr_len).decode("utf-8"))
                if header.get("kind") == "quit":
                    print("[edge-ml] quit", flush=True)
                    break

                image_bytes = recv_exact(conn, header["image_len"])
                print(f"[edge-ml] received image ({header['image_len']} B)", flush=True)

                t0 = time.perf_counter()
                batch = preprocess(image_bytes)
                interpreter.set_tensor(in_detail["index"], batch)
                interpreter.invoke()
                probs = interpreter.get_tensor(out_detail["index"])[0]
                elapsed_ms = (time.perf_counter() - t0) * 1000.0

                result = {
                    "op": "classify_result",
                    "top_k": top_k(probs, labels, k=3),
                    "edge_compute_ms": round(elapsed_ms, 3),
                    "model": "mobilenet_v2_1.0_224_quant",
                }
                print(f"[edge-ml] {result}", flush=True)
                conn.sendall((json.dumps(result) + "\n").encode("utf-8"))
            except Exception as exc:
                err = {"op": "error", "detail": str(exc)}
                try:
                    conn.sendall((json.dumps(err) + "\n").encode("utf-8"))
                except OSError:
                    pass
                print(f"[edge-ml] error: {exc}", flush=True)

    srv.close()


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
