#!/usr/bin/env python3
"""Connects an LSP client on stdin/stdout to the GDScript language server of Godot (a TCP port).

If an editor already serves the port, the bridge uses it. If not, it starts a headless editor for the
project and stops it again at the end.

Environment: GODOT (path of the Godot binary), GDSCRIPT_LSP_PORT (default 6005, the editor default).
"""
import os
import shutil
import socket
import subprocess
import sys
import threading
import time

PORT = int(os.environ.get("GDSCRIPT_LSP_PORT", "6005"))
START_SECONDS = 60


def find_godot():
    candidates = [os.environ.get("GODOT"), shutil.which("godot"), shutil.which("godot4"),
                  "/Applications/Godot.app/Contents/MacOS/Godot",
                  os.path.expanduser("~/Downloads/Godot.app/Contents/MacOS/Godot")]
    for path in candidates:
        if path and os.path.isfile(path):
            return path
    sys.exit("gdscript-lsp: Godot not found. Set the GODOT environment variable.")


def find_project():
    folder = os.getcwd()
    while not os.path.isfile(os.path.join(folder, "project.godot")):
        parent = os.path.dirname(folder)
        if parent == folder:
            sys.exit("gdscript-lsp: no project.godot at or above %s" % os.getcwd())
        folder = parent
    return folder


def connect():
    try:
        return socket.create_connection(("127.0.0.1", PORT), timeout=1)
    except OSError:
        return None


def main():
    editor = None
    server = connect()
    if server is None:
        editor = subprocess.Popen(
            [find_godot(), "--editor", "--headless", "--path", find_project(), "--lsp-port", str(PORT)],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        deadline = time.time() + START_SECONDS
        while server is None:
            if editor.poll() is not None or time.time() > deadline:
                editor.kill()
                sys.exit("gdscript-lsp: the Godot editor did not open port %d" % PORT)
            time.sleep(0.5)
            server = connect()
    server.settimeout(None)

    def send():
        while data := os.read(sys.stdin.fileno(), 65536):
            server.sendall(data)
        server.shutdown(socket.SHUT_RDWR)

    threading.Thread(target=send, daemon=True).start()
    try:
        while data := server.recv(65536):
            os.write(sys.stdout.fileno(), data)
    except OSError:
        pass
    finally:
        if editor is not None:
            editor.terminate()


if __name__ == "__main__":
    # Claude Code stops a server with SIGTERM: end through `finally`, so that the editor stops too.
    import signal
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    main()
