"""Verify the download size before handing any archive to the uploaders."""

import os
from pathlib import Path
import sys


MAX_BYTES = 200_000_000


def check_archives(paths, seconds, summary=None):
    oversized = []
    for path in paths:
        size = path.stat().st_size
        if not size:
            raise ValueError(f"{path.name} is empty")
        message = f"Packaged `{path.name}` in **{seconds} s** ({size / 1_000_000:.2f} MB)."
        print(message, flush=True)
        if summary:
            with open(summary, "a", encoding="utf-8") as output:
                output.write(message + "\n")
        if size > MAX_BYTES:
            oversized.append(path.name)
    if oversized:
        raise ValueError(
            f"Release exceeds the {MAX_BYTES:,}-byte download limit: {', '.join(oversized)}"
        )


if __name__ == "__main__":
    try:
        check_archives([Path(arg) for arg in sys.argv[2:]], int(sys.argv[1]), os.getenv("GITHUB_STEP_SUMMARY"))
    except ValueError as error:
        sys.exit(str(error))
    if ready := os.environ.get("APR_ARCHIVE_READY"):
        Path(ready).touch()
