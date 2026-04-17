"""
IPC client for Task 2. Sends a single hello message to the server over
the shared Unix domain socket and prints the reply.
"""
import os
import socket
import sys
import time

SOCK_PATH = "/tmp/ipc_sock/ipc.sock"


WAIT_ITERATIONS = 40  # 10 s at 0.25 s polling


def main() -> None:
    for _ in range(WAIT_ITERATIONS):
        if os.path.exists(SOCK_PATH):
            break
        time.sleep(0.25)
    else:
        print(f"[client] socket {SOCK_PATH} not found", file=sys.stderr)
        sys.exit(1)

    message = os.environ.get("IPC_MESSAGE", "hello from client")
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.connect(SOCK_PATH)
        s.sendall(message.encode("utf-8"))
        reply = s.recv(4096).decode("utf-8")
        print(f"[client] sent: {message}")
        print(f"[client] reply: {reply}")


if __name__ == "__main__":
    main()
