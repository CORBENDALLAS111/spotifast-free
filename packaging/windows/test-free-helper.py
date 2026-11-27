"""Smoke-test the packaged Windows playback helper over its stdin protocol."""

import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory


def main(app_dir: Path) -> None:
    executable = app_dir.resolve() / "spotifast-free-helper" / "electron.exe"
    with TemporaryDirectory(prefix="spotifast-free-test-") as profile:
        subprocess.run(
            [executable, "--headless"],
            input='{"cmd":"quit"}\n',
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            env={**os.environ, "SPOTIFAST_HELPER_PROFILE": profile},
            check=True,
            timeout=120,
        )


if __name__ == "__main__":
    main(Path(sys.argv[1]))
