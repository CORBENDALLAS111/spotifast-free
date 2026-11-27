"""Smoke-test the packaged Windows playback helper over its loopback protocol."""

import json
import os
from pathlib import Path
import secrets
import socket
import subprocess
import sys
from tempfile import TemporaryDirectory


def main(app_dir: Path) -> None:
    executable = app_dir.resolve() / "spotifast-free-helper" / "electron.exe"
    token = secrets.token_hex(16)
    with TemporaryDirectory(prefix="spotifast-free-test-") as profile, socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        listener.listen()
        listener.settimeout(30)
        with subprocess.Popen(
            [executable, "--headless"],
            env={
                **os.environ,
                "SPOTIFAST_HELPER_PROFILE": profile,
                "SPOTIFAST_HELPER_PORT": str(listener.getsockname()[1]),
                "SPOTIFAST_HELPER_TOKEN": token,
            },
        ) as helper:
            try:
                connection, _ = listener.accept()
                with connection, connection.makefile("rb") as messages:
                    connection.settimeout(90)
                    if messages.read(32) != token.encode("ascii"):
                        raise AssertionError("Helper did not authenticate")
                    for line in messages:
                        if json.loads(line).get("event") == "ready":
                            break
                    else:
                        raise AssertionError("Helper closed before reporting ready")
                    connection.sendall(b'{"cmd":"quit"}\n')
                    if helper.wait(timeout=15) != 0:
                        raise AssertionError("Helper did not exit cleanly")
            finally:
                if helper.poll() is None:
                    helper.kill()


if __name__ == "__main__":
    main(Path(sys.argv[1]))
