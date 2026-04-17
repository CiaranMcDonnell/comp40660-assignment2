"""
IPC server (listener) for Task 2.
Uses a Unix domain socket in a path shared via --ipc=container:<server>
+ a bind-mounted directory so two containers can share the socket file.

Bound socket path: /tmp/ipc_sock/ipc.sock
"""
import os
import socket
import sys

SOCK_DIR = "/tmp/ipc_sock"
SOCK_PATH = os.path.join(SOCK_DIR, "ipc.sock")


def main() -> None:
    os.makedirs(SOCK_DIR, exist_ok=True)
    if os.path.exists(SOCK_PATH):
        os.unlink(SOCK_PATH)

    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(SOCK_PATH)
    srv.listen(1)
    print(f"[server] listening on {SOCK_PATH}", flush=True)

    while True:
        conn, _ = srv.accept()
        with conn:
            data = conn.recv(4096)
            if not data:
                continue
            msg = data.decode("utf-8").strip()
            print(f"[server] received: {msg}", flush=True)
            conn.sendall(f"ack:{msg}".encode("utf-8"))


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
