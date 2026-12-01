"""Time-limit the build, including compression, before the packager starts uploading."""

import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile


def main(args):
    with tempfile.TemporaryDirectory() as work:
        ready = Path(work) / "archive-ready"
        env = dict(os.environ, APR_ARCHIVE_READY=str(ready),
                   APR_PACKAGER_TOOLS=str(Path(__file__).resolve().parent))
        with subprocess.Popen(["bash", *args], env=env, start_new_session=True) as packager:
            try:
                status = packager.wait(timeout=300)
            except subprocess.TimeoutExpired:
                if not ready.exists():
                    os.killpg(packager.pid, signal.SIGKILL)
                    raise SystemExit("Packaging exceeded five minutes before upload.")
                status = packager.wait()
        if status:
            return status
        if not ready.exists():
            raise SystemExit("WoW Packager exited without producing a release ZIP.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
